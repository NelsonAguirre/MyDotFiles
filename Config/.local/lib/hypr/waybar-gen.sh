#!/bin/bash
# Genera archivos de configuración de waybar usando variables de entorno

# Leer variables de entorno con valores por defecto
FONT="${WAYBAR_FONT:-JetBrainsMono Nerd Font}"
FONT_SIZE="${WAYBAR_FONT_SIZE:-12}"
ICON_SIZE="${WAYBAR_ICON_SIZE:-3}"

# Crear directorio si no existe
mkdir -p "$HOME/.config/waybar/modules"

# Función para generar archivos de módulos
generate_module() {
    local module="$1"
    local icon="$2"
    local format="$3"
    
    cat > "$HOME/.config/waybar/modules/${module}.json" << EOF
{
  "${module}": {
    "format": "<span font_desc='${FONT} ${FONT_SIZE}'>${icon} ${format}</span>",
    "rotate": 0
  }
}
EOF
}

# Generar módulos básicos (ejemplos - ajustar según necesites)
# CPU
cat > "$HOME/.config/waybar/modules/cpu.json" << EOF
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
cat > "$HOME/.config/waybar/modules/memory.json" << EOF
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
    "tooltip-format": " Memory usage: {percentage}%\n Used: {used:0.2f}GB / {total:0.2f}GB"
  }
}
EOF

# Backlight
cat > "$HOME/.config/waybar/modules/backlight.json" << EOF
{
  "backlight": {
    "rotate": 0,
    "format": "<span font_desc='${FONT} ${FONT_SIZE}'>{icon} {percent}%</span>",
    "format-icons": ["", "", "", "", "", "", "", "", ""],
    "on-scroll-up": "brightnessctl set +5%",
    "on-scroll-down": "brightnessctl set 5%-",
    "min-length": 6,
    "tooltip": true,
    "tooltip-format": "Backlight level: {icon} {percent}%"
  }
}
EOF

# Network
cat > "$HOME/.config/waybar/modules/network.json" << EOF
{
  "network": {
    "tooltip": true,
    "format-wifi": "<span font_desc='${FONT} ${FONT_SIZE}'>󰖩 </span>",
    "rotate": 0,
    "format-ethernet": "<span font_desc='${FONT} ${FONT_SIZE}'>󰈀 </span>",
    "tooltip-format": "Network: {essid}\nSignal: {signalStrength}%",
    "format-linked": "<span font_desc='${FONT} ${FONT_SIZE}'>󰈀 {ifname} (No IP)</span>",
    "format-disconnected": "<span font_desc='${FONT} ${FONT_SIZE}'>󰂐 </span>",
    "tooltip-format-disconnected": "Disconnected",
    "interval": 2
  }
}
EOF

# Pulseaudio
cat > "$HOME/.config/waybar/modules/pulseaudio.json" << EOF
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
cat > "$HOME/.config/waybar/modules/battery.json" << EOF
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

echo "Configuración de waybar generada con fuente: ${FONT} ${FONT_SIZE}"
