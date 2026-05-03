#!/usr/bin/env bash
# rofilaunch.sh — Lanzador de Rofi con temas
# Temas disponibles: config (por defecto), iconic, clipboard, simple, etc.

# Reiniciar rofi si ya está corriendo (toggle)
pkill rofi && exit 0

# ── Selección de tema ──────────────────────────────────
# Se puede sobrescribir con variables de entorno:
# ROFI_LAUNCH_RUN_STYLE, ROFI_LAUNCH_DRUN_STYLE, etc.
rofi_config="${ROFI_LAUNCH_STYLE:-config}"

# Argumentos base (sin iconos)
rofi_args=(-no-show-icons)

# ── Selección de modo ──────────────────────────────────────────
# drun: aplicaciones | window: ventanas | filebrowser: archivos | run: comandos
case "$1" in
    d | --drun)
        r_mode="drun"
        rofi_config="${ROFI_LAUNCH_DRUN_STYLE:-$rofi_config}"
        rofi_args+=("${ROFI_LAUNCH_DRUN_ARGS[@]:-}")
        ;;
    w | --window)
        r_mode="window"
        rofi_config="${ROFI_LAUNCH_WINDOW_STYLE:-$rofi_config}"
        rofi_args+=("${ROFI_LAUNCH_WINDOW_ARGS[@]:-}")
        ;;
    f | --filebrowser)
        r_mode="filebrowser"
        rofi_config="${ROFI_LAUNCH_FILEBROWSER_STYLE:-$rofi_config}"
        rofi_args+=("${ROFI_LAUNCH_FILEBROWSER_ARGS[@]:-}")
        ;;
    r | --run)
        r_mode="run"
        rofi_config="${ROFI_LAUNCH_RUN_STYLE:-$rofi_config}"
        rofi_args+=("${ROFI_LAUNCH_RUN_ARGS[@]:-}")
        ;;
    h | --help)
        echo -e "$(basename "$0") [action]"
        echo "d :  drun mode"
        echo "w :  window mode"
        echo "f :  filebrowser mode"
        echo "r :  run mode"
        exit 0
        ;;
    *)
        # Por defecto: modo drun
        r_mode="drun"
        ROFI_LAUNCH_DRUN_STYLE="${ROFI_LAUNCH_DRUN_STYLE:-$ROFI_LAUNCH_STYLE}"
        rofi_args+=("${ROFI_LAUNCH_DRUN_ARGS[@]:-}")
        rofi_config="${ROFI_LAUNCH_DRUN_STYLE:-$rofi_config}"
        ;;
esac

# ── Lanzar Rofi ────────────────────────────────────────────────
rofi -show "$r_mode" "${rofi_args[@]}" -theme "$rofi_config"
