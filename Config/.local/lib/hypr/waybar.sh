#!/usr/bin/env bash
# =============================================================================
# Waybar Launcher - Lanzador Simples de Waybar
# =============================================================================
# Este script lansa waybar con la configuración de MyDotFiles.
# Es una alternativa mínima al waybar.py de HyDE (1386 líneas).
#
# Uso:
#   waybar.sh          - Lanzar waybar
#   waybar.sh --restart - Reiniciar waybar
#   waybar.sh --stop    - Detener waybar
#
# Dependencias: waybar, jq (opcional para verificación)
# =============================================================================

WAYBAR_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/waybar"
WAYBAR_CONFIG="$WAYBAR_CONFIG_DIR/config.jsonc"
WAYBAR_PID_FILE="${XDG_RUNTIME_DIR:-/run/user/$UID}/waybar.pid"

# -----------------------------------------------------------------------------
# Funciones Auxiliares
# -----------------------------------------------------------------------------
check_waybar_running() {
    # Verifica si waybar está corriendo para el usuario actual
    pgrep -u "$USER" -x waybar > /dev/null
    return $?
}

get_waybar_pid() {
    # Obtiene el PID de waybar si está corriendo
    pgrep -u "$USER" -x waybar 2>/dev/null
}

# -----------------------------------------------------------------------------
# Función: Generar módulos con variables de entorno
# -----------------------------------------------------------------------------
generate_waybar_modules() {
    local FONT="${WAYBAR_FONT:-JetBrainsMono Nerd Font}"
    local FONT_SIZE="${WAYBAR_FONT_SIZE:-12}"
    local ICON_SIZE="${WAYBAR_ICON_SIZE:-3}"
    local MODULE_DIR="$WAYBAR_CONFIG_DIR/modules"
    
    mkdir -p "$MODULE_DIR"
    
    echo "Generando módulos con fuente: ${FONT} ${FONT_SIZE}"
    
    # CPU
    cat > "$MODULE_DIR/cpu.json" << EOF
{
  "cpu": {
    "interval": 10,
    "format": "<span font_desc='${FONT} ${FONT_SIZE}'>󰍛 {usage}%</span>",
    "rotate": 0,
    "format-alt": "{icon0}{icon1}{icon2}{icon3}",
    "format-icons": ["▁", "▂", "▃", "▄", "▅", "▆", "▇", "█"]
  }
}
EOF

    # Memory
    cat > "$MODULE_DIR/memory.json" << EOF
{
  "memory": {
    "states": { "c": 90, "h": 60, "m": 30 },
    "interval": 30,
    "format": "<span font_desc='${FONT} ${FONT_SIZE}'> {used}GB</span>",
    "rotate": 0,
    "format-m": "<span font_desc='${FONT} ${FONT_SIZE}'> {used}GB</span>",
    "format-h": "<span font_desc='${FONT} ${FONT_SIZE}'> {used}GB</span>",
    "format-c": "<span font_desc='${FONT} ${FONT_SIZE}'> {used}GB</span>",
    "format-alt": "<span font_desc='${FONT} ${FONT_SIZE}'> {percentage}%</span>",
    "max-length": 10,
    "tooltip": true,
    "tooltip-format": " Memory: {percentage}%\n Used: {used:0.2f}GB / {total:0.2f}GB"
  }
}
EOF

    # Backlight
    cat > "$MODULE_DIR/backlight.json" << EOF
{
  "backlight": {
    "rotate": 0,
    "format": "<span font_desc='${FONT} ${FONT_SIZE}'>{icon} {percent}%</span>",
    "format-icons": ["", "", "", "", "", "", "", "", ""],
    "on-scroll-up": "brightnessctl set +5%",
    "on-scroll-down": "brightnessctl set 5%-",
    "min-length": 6,
    "tooltip": true,
    "tooltip-format": "Backlight: {icon} {percent}%"
  }
}
EOF

    # Network
    cat > "$MODULE_DIR/network.json" << EOF
{
  "network": {
    "tooltip": true,
    "format-wifi": "<span font_desc='${FONT} ${FONT_SIZE}'>󰖩 </span>",
    "format-ethernet": "<span font_desc='${FONT} ${FONT_SIZE}'>󰈀 </span>",
    "tooltip-format": "WiFi: {essid}\nSignal: {signalStrength}%",
    "format-linked": "<span font_desc='${FONT} ${FONT_SIZE}'>󰈀 {ifname} (No IP)</span>",
    "format-disconnected": "<span font_desc='${FONT} ${FONT_SIZE}'>󰂐 </span>",
    "interval": 2
  }
}
EOF

    # Pulseaudio
    cat > "$MODULE_DIR/pulseaudio.json" << EOF
{
  "pulseaudio": {
    "format": "<span font_desc='${FONT} ${FONT_SIZE}'>{icon} {volume}%</span>",
    "rotate": 0,
    "format-muted": "<span font_desc='${FONT} ${FONT_SIZE}'>󰝟</span>",
    "on-click": "pavucontrol-qt -t 3 || pavucontrol -t 3",
    "on-click-right": "pamixer --get-volume-human",
    "on-click-middle": "pamixer -t",
    "on-scroll-up": "pamixer -i 5",
    "on-scroll-down": "pamixer -d 5",
    "tooltip-format": "{icon} {desc} // {volume}%",
    "scroll-step": 5,
    "format-icons": {
      "headphone": "",
      "hands-free": "",
      "headset": "",
      "phone": "",
      "portable": "",
      "car": "",
      "default": ["", "", ""]
    }
  }
}
EOF

    # Battery
    cat > "$MODULE_DIR/battery.json" << EOF
{
  "battery": {
    "states": { "good": 95, "warning": 30, "critical": 20 },
    "format": "<span font_desc='${FONT} ${FONT_SIZE}'>{icon} {capacity}%</span>",
    "rotate": 0,
    "format-charging": "<span font_desc='${FONT} ${FONT_SIZE}'>󰂎 {capacity}%</span>",
    "format-plugged": "<span font_desc='${FONT} ${FONT_SIZE}'>󰂎 {capacity}%</span>",
    "format-alt": "<span font_desc='${FONT} ${FONT_SIZE}'>{time} {icon}</span>",
    "format-icons": ["󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"]
  }
}
EOF

    echo "Módulos generados correctamente."
    
    # Generar style.css con variables de entorno
    cat > "$WAYBAR_CONFIG_DIR/style.css" << EOF
/* Estilo para waybar - Escala de grises */
/* Generado automáticamente usando variables de entorno */

/* Ventana principal */
window#waybar {
    background: #1a1a1a;
    color: #c0c0c0;
    border: 2px solid #333333;
    border-radius: 12px;
    font-family: "${FONT}";
    font-size: ${FONT_SIZE}px;
}

/* Módulos generales */
.module {
    color: #c0c0c0;
    padding: 0em 0.5em;
    margin: 0.3em 0.1em;
    font-size: ${FONT_SIZE}px;
}

/* Workspaces - Hyprland convierte '/' a '__' */
#hyprland__workspaces button {
    padding: 0em 0.3em;
    margin: 0.3em 0.1em;
    color: #808080;
    box-shadow: none;
    text-shadow: none;
    font-family: "${FONT}";
    font-size: ${FONT_SIZE}px;
}

#hyprland__workspaces button.active {
    background: #4a9eff;
    color: #1a1a1a;
    border-radius: 5px;
    padding: 0.2em 1.2em;
}

#hyprland__workspaces button:hover {
    background: #6ab4fa;
    color: #1a1a1a;
    border-radius: 5px;
}

/* Window title */
#hyprland__window {
    color: #c0c0c0;
    padding: 0em 0.5em;
    font-family: "${FONT}";
    font-size: ${FONT_SIZE}px;
}

/* Clock */
#clock {
    color: #c0c0c0;
    font-family: "${FONT}";
    font-size: ${FONT_SIZE}px;
}

/* CPU y Memory */
#cpu,
#memory {
    color: #a6e3a1;
    font-family: "${FONT}";
    font-size: ${FONT_SIZE}px;
}

/* Brightness */
#backlight {
    color: #fab387;
    font-family: "${FONT}";
    font-size: ${FONT_SIZE}px;
}

/* Network */
#network {
    color: #89b4fa;
    font-family: "${FONT}";
    font-size: ${FONT_SIZE}px;
}

/* Audio */
#pulseaudio {
    color: #4a9eff;
    font-family: "${FONT}";
    font-size: ${FONT_SIZE}px;
}

/* Battery */
#battery {
    color: #a6e3a1;
    font-family: "${FONT}";
    font-size: ${FONT_SIZE}px;
}

/* Power button */
#custom-power {
    color: #f38ba8;
    padding: 0em 0.8em;
    font-family: "${FONT}";
    font-size: ${FONT_SIZE}px;
}

#custom-power:hover {
    background: #f38ba8;
    color: #1a1a1a;
    border-radius: 5px;
}

/* Tooltip */
tooltip {
    background: #2a2a2a;
    color: #c0c0c0;
    border: 1px solid #333333;
    border-radius: 8px;
    font-family: "${FONT}";
    font-size: ${FONT_SIZE}px;
}

/* Menú */
menu {
    background: #2a2a2a;
    color: #c0c0c0;
    font-family: "${FONT}";
    font-size: ${FONT_SIZE}px;
}

menu menuitem:hover {
    background: #3a3a3a;
    color: #c0c0c0;
}

/* Tray */
#tray {
    padding: 0em 0.3em;
    font-size: ${FONT_SIZE}px;
}
EOF

    echo "Archivo de estilo generado con fuente: ${FONT} ${FONT_SIZE}px"
    
    # Generar módulos custom (power, etc.)
    mkdir -p "$MODULE_DIR/custom"
    
    # Power button
    cat > "$MODULE_DIR/custom/power.json" << EOF
{
  "format": "<span font_desc='${FONT} ${FONT_SIZE}'></span>",
  "tooltip": "Power menu",
  "on-click": "${HOME}/.local/lib/hypr/logoutlaunch.sh"
}
EOF
    
    echo "Módulos custom generados."
}

# -----------------------------------------------------------------------------
# Función: Detener Waybar
# -----------------------------------------------------------------------------
stop_waybar() {
    if check_waybar_running; then
        local pid=$(get_waybar_pid)
        echo "Deteniendo Waybar (PID: $pid)..."
        kill "$pid" 2>/dev/null
        sleep 0.5
        # Fuerza si sigue corriendo
        if check_waybar_running; then
            kill -9 "$pid" 2>/dev/null
        fi
        rm -f "$WAYBAR_PID_FILE"
        echo "Waybar detenido."
    else
        echo "Waybar no está corriendo."
    fi
}

# -----------------------------------------------------------------------------
# Función: Lanzar Waybar
# -----------------------------------------------------------------------------
start_way_bar() {
    # Genera módulos con variables de entorno
    generate_waybar_modules
    
    # Verifica que el archivo de configuración exista
    if [ ! -f "$WAYBAR_CONFIG" ]; then
        echo "Error: No se encontró $WAYBAR_CONFIG"
        echo "Ejecuta: mkdir -p $WAYBAR_CONFIG_DIR && touch config.jsonc"
        exit 1
    fi
    
    # Verifica que waybar esté instalado
    if ! command -v waybar &> /dev/null; then
        echo "Error: waybar no está instalado."
        exit 1
    fi
    
    # Si ya está corriendo, no lanzar otra instancia
    if check_waybar_running; then
        echo "Waybar ya está corriendo (PID: $(get_waybar_pid))"
        return 0
    fi
    
    echo "Lanzando Waybar..."
    # Lanza waybar sin nohup (systemd o Hyprland gestiona el proceso)
    waybar -c "$WAYBAR_CONFIG" &
    local pid=$!
    echo $pid > "$WAYBAR_PID_FILE"
    echo "Waybar lanzado (PID: $pid)"
}

# -----------------------------------------------------------------------------
# Función: Reiniciar Waybar
# -----------------------------------------------------------------------------
restart_waybar() {
    echo "Reiniciando Waybar..."
    stop_waybar
    sleep 1
    start_way_bar
}

# -----------------------------------------------------------------------------
# Función: Mostrar Estado
# -----------------------------------------------------------------------------
status_waybar() {
    if check_waybar_running; then
        echo "Waybar está corriendo (PID: $(get_waybar_pid))"
    else
        echo "Waybar no está corriendo."
    fi
}

# -----------------------------------------------------------------------------
# Procesamiento de Argumentos
# -----------------------------------------------------------------------------
case "$1" in
    --stop|-s)
        stop_waybar
        ;;
    --restart|-r)
        restart_waybar
        ;;
    --status|-t)
        status_waybar
        ;;
    --help|-h)
        echo "Uso: $(basename "$0") [opción]"
        echo "Opciones:"
        echo "  --start, -s    Lanzar waybar (por defecto)"
        echo "  --stop, -s     Detener waybar"
        echo "  --restart, -r  Reiniciar waybar"
        echo "  --status, -t   Mostrar estado"
        echo "  --help, -h    Mostrar esta ayuda"
        ;;
    *)
        start_way_bar
        ;;
esac
