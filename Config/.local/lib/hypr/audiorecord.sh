#!/usr/bin/env bash
# =============================================================================
# Audio Record - Grabación de audio del sistema con FFmpeg para Hyprland
# =============================================================================
# Uso:
#   audiorecord.sh [--copy-path] [--save-dir RUTA]
#
# Si ya hay una grabación activa, cualquier invocación del script la detiene.
# Al finalizar, valida con ffprobe que el archivo tenga stream de audio.
# =============================================================================

set -u

APP_NAME="Audio Record"
STATE_DIR="${XDG_RUNTIME_DIR:-/tmp}/hypr-audiorecord"
PID_FILE="$STATE_DIR/pid"
OUT_FILE="$STATE_DIR/output"
COPY_FILE="$STATE_DIR/copy_path"
LOG_FILE="$STATE_DIR/ffmpeg.log"
SAVE_DIR="${XDG_MUSIC_DIR:-$HOME/Music}/Recordings"

notify() {
	notify-send -a "$APP_NAME" "$@" 2>/dev/null || true
}

usage() {
	cat <<USAGE
Uso: $(basename "$0") [--copy-path] [--save-dir RUTA]

Opciones:
  --copy-path       Copia al portapapeles la ruta completa del audio al finalizar
  --save-dir RUTA   Guarda el audio en la carpeta indicada
USAGE
}

require_cmd() {
	if ! command -v "$1" >/dev/null 2>&1; then
		notify "Falta dependencia" "$1 no está instalado o no está en PATH"
		exit 1
	fi
}

active_pid() {
	if [[ -f "$PID_FILE" ]]; then
		local pid
		pid="$(cat "$PID_FILE" 2>/dev/null || true)"
		if [[ "$pid" =~ ^[0-9]+$ ]] && kill -0 "$pid" 2>/dev/null; then
			printf '%s\n' "$pid"
			return 0
		fi
	fi
	return 1
}

stop_recording() {
	local pid="$1"
	local output=""
	[[ -f "$OUT_FILE" ]] && output="$(cat "$OUT_FILE" 2>/dev/null || true)"

	kill -INT "$pid" 2>/dev/null || true
	if [[ -n "$output" ]]; then
		notify "Deteniendo grabación de audio" "$output"
	else
		notify "Deteniendo grabación de audio"
	fi
}

cleanup_state() {
	rm -f "$PID_FILE" "$OUT_FILE" "$COPY_FILE"
}

copy_path_if_requested() {
	local output="$1"
	local copy_requested="$2"

	if [[ "$copy_requested" == "1" ]]; then
		if command -v wl-copy >/dev/null 2>&1; then
			printf '%s' "$output" | wl-copy
			notify "Ruta copiada" "$output"
		else
			notify "No se pudo copiar ruta" "wl-copy no está disponible"
		fi
	fi
}

validate_recording() {
	local output="$1"

	if [[ ! -s "$output" ]]; then
		notify "Audio inválido" "El archivo no existe o está vacío: $output"
		return 1
	fi

	if ! command -v ffprobe >/dev/null 2>&1; then
		notify "Audio guardado" "No se pudo validar: ffprobe no está disponible\n$output"
		return 0
	fi

	local audio_streams
	audio_streams="$(ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$output" 2>/dev/null | wc -l)"

	if ((audio_streams > 0)); then
		notify "Audio guardado" "Audio OK\n$output"
		return 0
	fi

	notify "Audio incompleto" "No se detectó stream de audio\n$output"
	return 1
}

get_default_sink_monitor() {
	local sink monitor
	sink="$(pactl info 2>/dev/null | awk -F': ' '/^Default Sink:/ {print $2; exit}')"
	[[ -n "$sink" ]] || return 1
	monitor="${sink}.monitor"

	if pactl list short sources 2>/dev/null | awk '{print $2}' | grep -Fxq "$monitor"; then
		printf '%s\n' "$monitor"
		return 0
	fi

	return 1
}

parse_args() {
	COPY_PATH="0"

	while (($#)); do
		case "$1" in
		--copy-path)
			COPY_PATH="1"
			shift
			;;
		--save-dir)
			if [[ $# -lt 2 || -z "$2" ]]; then
				usage
				exit 1
			fi
			SAVE_DIR="$2"
			shift 2
			;;
		--save-dir=*)
			SAVE_DIR="${1#--save-dir=}"
			if [[ -z "$SAVE_DIR" ]]; then
				usage
				exit 1
			fi
			shift
			;;
		-h | --help)
			usage
			exit 0
			;;
		*)
			usage
			exit 1
			;;
		esac
	done
}

start_recording() {
	require_cmd ffmpeg
	require_cmd pactl

	local audio_device output
	audio_device="$(get_default_sink_monitor || true)"
	if [[ -z "$audio_device" ]]; then
		notify "Audio del sistema no disponible" "No se encontró monitor del sink por defecto"
		exit 1
	fi

	mkdir -p "$SAVE_DIR" "$STATE_DIR"
	output="$SAVE_DIR/$(date +'%Y-%m-%d_%H-%M-%S')_system-audio.m4a"

	: >"$LOG_FILE"
	ffmpeg \
		-hide_banner \
		-nostdin \
		-y \
		-f pulse \
		-i "$audio_device" \
		-c:a aac \
		-b:a 192k \
		"$output" >"$LOG_FILE" 2>&1 &
	local recorder_pid=$!

	printf '%s\n' "$recorder_pid" >"$PID_FILE"
	printf '%s\n' "$output" >"$OUT_FILE"
	printf '%s\n' "$COPY_PATH" >"$COPY_FILE"

	sleep 0.35
	if ! kill -0 "$recorder_pid" 2>/dev/null; then
		cleanup_state
		local log_excerpt
		log_excerpt="$(tail -n 8 "$LOG_FILE" 2>/dev/null || true)"
		notify "No se pudo iniciar grabación de audio" "${log_excerpt:-ffmpeg terminó inmediatamente}"
		exit 1
	fi

	notify "Grabando audio del sistema" "Audio: $audio_device\n$output"

	wait "$recorder_pid"
	local status=$?

	local copy_requested="$COPY_PATH"
	[[ -f "$COPY_FILE" ]] && copy_requested="$(cat "$COPY_FILE" 2>/dev/null || printf '%s' "$COPY_PATH")"

	cleanup_state

	validate_recording "$output"
	copy_path_if_requested "$output" "$copy_requested"

	exit "$status"
}

main() {
	parse_args "$@"

	if pid="$(active_pid)"; then
		stop_recording "$pid"
		exit 0
	fi

	start_recording
}

main "$@"
