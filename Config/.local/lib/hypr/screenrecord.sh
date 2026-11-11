#!/usr/bin/env bash
# =============================================================================
# Screen Record - Grabación de pantalla con wf-recorder para Hyprland
# =============================================================================
# Uso:
#   screenrecord.sh screen [--copy-path] [--save-dir RUTA]      # Pantalla completa + audio sistema
#   screenrecord.sh area [--copy-path] [--save-dir RUTA]        # Selección + audio sistema
#   screenrecord.sh screen-mic [--copy-path] [--save-dir RUTA]  # Pantalla completa + micrófono
#   screenrecord.sh area-mic [--copy-path] [--save-dir RUTA]    # Selección + micrófono
#
# Si ya hay una grabación activa, cualquier invocación del script la detiene.
# Al finalizar, valida con ffprobe que el archivo tenga stream de vídeo y audio.
#
# Color:
#   Usa H.264 con yuv420p para máxima compatibilidad con reproductores HTML5
#   como Obsidian/Electron/Chromium.
# =============================================================================

set -u

APP_NAME="Screen Record"
STATE_DIR="${XDG_RUNTIME_DIR:-/tmp}/hypr-screenrecord"
PID_FILE="$STATE_DIR/pid"
OUT_FILE="$STATE_DIR/output"
COPY_FILE="$STATE_DIR/copy_path"
LOG_FILE="$STATE_DIR/wf-recorder.log"
SAVE_DIR="${XDG_VIDEOS_DIR:-$HOME/Videos}/Recordings"

notify() {
	notify-send -a "$APP_NAME" "$@" 2>/dev/null || true
}

notify_countdown() {
	local title="$1"
	local body="$2"
	local notification_id=""

	if notification_id="$(notify-send -a "$APP_NAME" -p -t 900 "$title" "$body" 2>/dev/null)"; then
		sleep 1.1
		if [[ "$notification_id" =~ ^[0-9]+$ ]] && command -v gdbus >/dev/null 2>&1; then
			gdbus call \
				--session \
				--dest org.freedesktop.Notifications \
				--object-path /org/freedesktop/Notifications \
				--method org.freedesktop.Notifications.CloseNotification \
				"$notification_id" >/dev/null 2>&1 || true
		fi
	else
		notify "$title" "$body"
		sleep 1.1
	fi
}

usage() {
	cat <<USAGE
Uso: $(basename "$0") <modo> [--copy-path] [--save-dir RUTA]

Modos:
  screen       Pantalla completa + audio del sistema
  area         Selección de área + audio del sistema
  screen-mic   Pantalla completa + micrófono
  area-mic     Selección de área + micrófono

Opciones:
  --copy-path       Copia al portapapeles la ruta completa del vídeo al finalizar
  --save-dir RUTA   Guarda el vídeo en la carpeta indicada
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
		notify "Deteniendo grabación" "$output"
	else
		notify "Deteniendo grabación"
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
		notify "Grabación inválida" "El archivo no existe o está vacío: $output"
		return 1
	fi

	if ! command -v ffprobe >/dev/null 2>&1; then
		notify "Grabación guardada" "No se pudo validar: ffprobe no está disponible\n$output"
		return 0
	fi

	local video_streams audio_streams
	video_streams="$(ffprobe -v error -select_streams v -show_entries stream=index -of csv=p=0 "$output" 2>/dev/null | wc -l)"
	audio_streams="$(ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$output" 2>/dev/null | wc -l)"

	if ((video_streams > 0 && audio_streams > 0)); then
		notify "Grabación guardada" "Vídeo y audio OK\n$output"
		return 0
	fi

	if ((video_streams == 0 && audio_streams == 0)); then
		notify "Grabación incompleta" "No se detectó vídeo ni audio\n$output"
	elif ((video_streams == 0)); then
		notify "Grabación incompleta" "No se detectó stream de vídeo\n$output"
	else
		notify "Grabación incompleta" "No se detectó stream de audio\n$output"
	fi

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

get_default_microphone() {
	local source
	source="$(pactl info 2>/dev/null | awk -F': ' '/^Default Source:/ {print $2; exit}')"

	if [[ -n "$source" && "$source" != *.monitor ]]; then
		printf '%s\n' "$source"
		return 0
	fi

	pactl list short sources 2>/dev/null | awk '$2 !~ /\.monitor$/ {print $2; exit}'
}

parse_args() {
	MODE=""
	COPY_PATH="0"

	while (($#)); do
		case "$1" in
		screen | area | screen-mic | area-mic)
			MODE="$1"
			shift
			;;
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
	require_cmd wf-recorder
	require_cmd pactl

	local capture_mode audio_mode label audio_device geometry output

	case "$MODE" in
	screen)
		capture_mode="screen"
		audio_mode="system"
		label="screen-system"
		;;
	area)
		capture_mode="area"
		audio_mode="system"
		label="area-system"
		require_cmd slurp
		;;
	screen-mic)
		capture_mode="screen"
		audio_mode="mic"
		label="screen-mic"
		;;
	area-mic)
		capture_mode="area"
		audio_mode="mic"
		label="area-mic"
		require_cmd slurp
		;;
	*)
		usage
		exit 1
		;;
	esac

	if [[ "$audio_mode" == "system" ]]; then
		audio_device="$(get_default_sink_monitor || true)"
		if [[ -z "$audio_device" ]]; then
			notify "Audio del sistema no disponible" "No se encontró monitor del sink por defecto"
			exit 1
		fi
	else
		audio_device="$(get_default_microphone || true)"
		if [[ -z "$audio_device" ]]; then
			notify "Micrófono no disponible" "No se encontró una fuente de audio de micrófono"
			exit 1
		fi
	fi

	if [[ "$capture_mode" == "area" ]]; then
		geometry="$(slurp 2>/dev/null || true)"
		if [[ -z "$geometry" ]]; then
			notify "Grabación cancelada" "No se seleccionó ningún área"
			exit 0
		fi
	fi

	mkdir -p "$SAVE_DIR" "$STATE_DIR"
	output="$SAVE_DIR/$(date +'%Y-%m-%d_%H-%M-%S')_${label}.mp4"

	local args=(
		--audio="$audio_device"
		-c libx264
		-x yuv420p
		-p preset=veryfast
		-p crf=23
		-f "$output"
	)
	if [[ "$capture_mode" == "area" ]]; then
		args+=(-g "$geometry")
	fi

	notify_countdown "Grabación iniciará" "$label\nLa notificación se cerrará antes de grabar"

	: >"$LOG_FILE"
	wf-recorder "${args[@]}" >"$LOG_FILE" 2>&1 &
	local recorder_pid=$!

	printf '%s\n' "$recorder_pid" >"$PID_FILE"
	printf '%s\n' "$output" >"$OUT_FILE"
	printf '%s\n' "$COPY_PATH" >"$COPY_FILE"

	sleep 0.35
	if ! kill -0 "$recorder_pid" 2>/dev/null; then
		cleanup_state
		local log_excerpt
		log_excerpt="$(tail -n 5 "$LOG_FILE" 2>/dev/null || true)"
		notify "No se pudo iniciar grabación" "${log_excerpt:-wf-recorder terminó inmediatamente}"
		exit 1
	fi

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

	# Fallback por si wf-recorder quedó activo sin estado local.
	if pgrep -x wf-recorder >/dev/null 2>&1; then
		pkill -INT -x wf-recorder || true
		notify "Deteniendo grabación" "Se encontró wf-recorder activo sin estado local"
		exit 0
	fi

	start_recording
}

main "$@"
