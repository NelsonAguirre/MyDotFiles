#!/usr/bin/env bash
# =============================================================================
# Sugerencias de Atajos - Visualizador de Atajos de Teclado de Hyprland con Rofi
# =============================================================================
# Este script muestra todos los atajos configurados de Hyprland en un menú
# searchable de rofi. Permite a los usuarios:
#   - Ver todos los atajos organizados por categorías
#   - Buscar y filtrar atajos
#   - Ejecutar atajos seleccionados directamente desde el menú
#   - Repetir acciones para atajos marcados como "repeat"
#
# Dependencias: rofi, hyprctl, jq, python3 (para hint-hyprland.py)
# Variables de entorno (todas opcionales con valores por defecto):
#   ROFI_KEYBIND_HINT_WIDTH  - Ancho del menú (por defecto: 35em)
#   ROFI_KEYBIND_HINT_HEIGHT - Alto del menú (por defecto: 35em)
#   ROFI_KEYBIND_HINT_LINE   - Número de líneas visibles (por defecto: 13)
#   ROFI_KEYBIND_HINT_SCALE  - Escala/tamaño de fuente (por defecto: 10)
#   ROFI_SCALE               - Escala de fuente alternativa
#   ROFI_KEYBIND_HINT_FONT   - Nombre de la fuente (por defecto: JetBrainsMono Nerd Font)
#   ROFI_FONT                - Fuente alternativa
#   ROFI_ICON_THEME          - Nombre del tema de iconos
#   ROFI_KEYBIND_HINT_STYLE  - Estilo del tema de rofi (por defecto: clipboard)
# =============================================================================

# Cierra cualquier instancia existente de rofi para evitar conflictos
pkill -x rofi && exit

# Obtiene el directorio del script para resolución de rutas relativas
# Esto permite que el script encuentre hint-hyprland.py sin importar cómo se llame
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# -----------------------------------------------------------------------------
# Configuración y Rutas
# -----------------------------------------------------------------------------
# Directorio de configuración (usa XDG_CONFIG_HOME o ~/.config por defecto)
confDir="${XDG_CONFIG_HOME:-$HOME/.config}"
keyconfDir="$confDir/hypr"
# Archivo de caché para no regenerar la lista cada vez
kb_cache="$XDG_RUNTIME_DIR/hypr/keybinds_hint.rofi"

# Crea el directorio de caché si es necesario
mkdir -p "$(dirname "$kb_cache")"

# -----------------------------------------------------------------------------
# Generación de Lista de Atajos
# -----------------------------------------------------------------------------
# Intenta leer desde la caché primero; si no existe o está vacía,
# la regenera llamando a hint-hyprland.py y guarda en caché
output="$(if
    ! cat "$kb_cache" 2> /dev/null
then
    "${SCRIPT_DIR}/hint-hyprland.py" --format rofi | tee "$kb_cache"
fi)"

# -----------------------------------------------------------------------------
# Verificaciones de Validación
# -----------------------------------------------------------------------------
# Verifica si los atajos se generaron exitosamente
if [ -z "$output" ]; then
    notify-send "Sugerencia de Atajos" "Error al inicializar."
    exit 0
fi

# Si rofi no está instalado, muestra la salida en terminal
if ! command -v rofi &> /dev/null; then
    echo "$output"
    echo "rofi no detectado. Mostrando en terminal en su lugar."
    exit 0
fi

# -----------------------------------------------------------------------------
# Obtener Configuración de Hyprland para Temas de Rofi
# -----------------------------------------------------------------------------
# Obtiene redondeo y tamaño de borde actual de Hyprland para coincidir con la apariencia
hypr_border=${hypr_border:-$(hyprctl -j getoption decoration:rounding | jq '.int')}
hypr_width=${hypr_width:-$(hyprctl -j getoption general:border_size | jq '.int')}
# Calcula radios de borde para ventana (1.5x) y elementos
wind_border=$((hypr_border * 3 / 2))
elem_border=$([ "$hypr_border" -eq 0 ] && echo "5" || echo "$hypr_border")

# -----------------------------------------------------------------------------
# Configuración de Apariencia de Rofi
# -----------------------------------------------------------------------------
# Aplica dimensiones definidas por usuario o valores por defecto
kb_hint_width="${ROFI_KEYBIND_HINT_WIDTH:-35em}"
kb_hint_height="${ROFI_KEYBIND_HINT_HEIGHT:-35em}"
kb_hint_line="${ROFI_KEYBIND_HINT_LINE:-13}"

# Construye cadenas de anulación de tema para rofi
r_width="width: ${kb_hint_width};"
r_height="height: ${kb_hint_height};"
r_listview="listview { lines: ${kb_hint_line}; }"
# Estilo de ventana: dimensiones, bordes y border-radius para todos los elementos
r_override="window {$r_height $r_width border: ${hypr_width}px; border-radius: ${wind_border}px;} entry {border-radius: ${elem_border}px;} element {border-radius: ${elem_border}px;} $r_listview "

# -----------------------------------------------------------------------------
# Configuración de Fuente
# -----------------------------------------------------------------------------
# Usa variables de entorno o valores por defecto sensatos
font_scale="${ROFI_KEYBIND_HINT_SCALE:-${ROFI_SCALE:-10}}"
font_name="${ROFI_KEYBIND_HINT_FONT:-${ROFI_FONT:-JetBrainsMono Nerd Font}}"
font_override="* {font: \"${font_name} $font_scale\";}"

# -----------------------------------------------------------------------------
# Configuración de Tema de Iconos
# -----------------------------------------------------------------------------
# Intenta obtener el tema de iconos desde el color de borde activo de Hyprland, o usa Adwaita
icon_theme="${ROFI_ICON_THEME:-$(hyprctl -j getoption general:col.active_border 2>/dev/null | jq -r '.str' 2>/dev/null || echo "Adwaita")}"
icon_override="configuration {icon-theme: \"$icon_theme\";}"

# -----------------------------------------------------------------------------
# Mostrar Menú de Atajos con Rofi
# -----------------------------------------------------------------------------
# Envía los atajos formateados al modo dmenu de rofi
# -display-columns 1: Muestra solo la primera columna (teclas + descripción)
# -display-column-separator ":::" - Usa ::: como separador interno (no se muestra)
# La salida se pasa por sed para extraer la información del atajo seleccionado
selected=$(echo -e "$output" | rofi -dmenu -p \
    -theme-str "entry { placeholder: \"\t⌨️ Atajos de Teclado \";}" \
    " Atajos \t\tﴕ Descripción" \
    -p -i \
    -display-columns 1 \
    -display-column-separator ":::" \
    -theme-str "$font_override" \
    -theme-str "$r_override" \
    -theme-str "$icon_override" \
    -theme "${ROFI_KEYBIND_HINT_STYLE:-clipboard}" | sed 's/.*\s*//')

# Sale si el usuario canceló (presionó ESC)
if [ -z "$selected" ]; then exit 0; fi

# -----------------------------------------------------------------------------
# Analizar Atajo Seleccionado
# -----------------------------------------------------------------------------
# Extrae dispatcher, argumento y bandera de repetición de la entrada seleccionada
# Formato: "teclas ::: dispatcher ::: arg ::: repeat ::: metadatos"
dispatch=$(awk -F ':::' '{print $2}' <<< "$selected" | xargs)
arg=$(awk -F ':::' '{print $3}' <<< "$selected" | xargs)
repeat=$(awk -F ':::' '{print $4}' <<< "$selected" | xargs)

# -----------------------------------------------------------------------------
# Ejecutar Atajo Seleccionado
# -----------------------------------------------------------------------------
# Función RUN: Ejecuta el comando hyprctl dispatch
# Si falla con "Not enough arguments", reinicia el script (exec $0)
RUN() {
    case "$(eval "hyprctl dispatch '$dispatch' '$arg'")" in *"Not enough arguments"*) exec $0 ;; esac
}

# Solo ejecuta si tenemos un dispatcher válido único
if [ -n "$dispatch" ] && [ "$(echo "$dispatch" | wc -l)" -eq 1 ]; then
    # Verifica si este atajo debe ser repetible
    if [ "$repeat" = repeat ]; then
        # Muestra un mensaje de repetición que permite al usuario ejecutar el comando múltiples veces
        while true; do
            repeat_command=$(echo -e "Repetir" | rofi -dmenu -no-custom -p - "[Enter] repetir; [ESC] salir" -theme "notification")
            if [ "$repeat_command" = "Repetir" ]; then
                RUN
            else
                exit 0
            fi
        done
    else
        # Ejecuta una vez y sale
        RUN
    fi
else
    # Si algo salió mal, reinicia el script
    exec $0
fi
