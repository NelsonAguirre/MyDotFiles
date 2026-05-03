#!/usr/bin/env bash
# =============================================================================
# ClipHist - Gestión de historial de portapapeles con Rofi y Cliphist
# =============================================================================
# Este script proporciona una interfaz completa para gestionar el historial
# del portapapeles usando cliphist (de wl-clipboard) y rofi.
#
# Funcionalidades:
#   - Ver y copiar elementos del historial
#   - Eliminar elementos individuales o todo el historial
#   - Gestionar favoritos (añadir, ver, eliminar)
#   - Historial de imágenes (si está habilitado)
#   - OCR en imágenes del portapapeles (requiere tesseract)
#
# Dependencias: cliphist (wl-clipboard), rofi, wl-copy, wl-paste, jq
#              tesseract (opcional, para OCR)
#
# Variables de entorno (definir en env_vars.conf):
#   ROFI_CLIPHIST_STYLE   - Tema de rofi (por defecto: clipboard)
#   ROFI_CLIPHIST_SCALE  - Escala de fuente (por defecto: ROFI_SCALE o 10)
#   ROFI_CLIPHIST_FONT   - Fuente (por defecto: ROFI_FONT o JetBrainsMono Nerd Font)
#   ROFI_SCALE            - Escala general de rofi
#   ROFI_FONT             - Fuente general de rofi
#   CLIPHIST_IMAGE_HISTORY - Habilitar historial de imágenes (true/false)
# =============================================================================

# Cierra cualquier instancia previa de rofi para este usuario
pkill -u "$USER" rofi && exit 0

# -----------------------------------------------------------------------------
# Configuración de rutas y archivos
# -----------------------------------------------------------------------------
# Obtiene directorio del script para rutas relativas
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Directorio de caché para favoritos
cache_dir="${XDG_CACHE_HOME:-$HOME/.cache/cliphist}"
favorites_file="$cache_dir/favorites"

# Migración: si existe archivo antiguo en HOME, muévelo a nueva ubicación
[ -f "$HOME/.cliphist_favorites" ] && {
    mkdir -p "$cache_dir"
    mv "$HOME/.cliphist_favorites" "$favorites_file"
}

# Configuración de tema rofi
cliphist_style="${ROFI_CLIPHIST_STYLE:-clipboard}"

# -----------------------------------------------------------------------------
# Procesamiento de Eliminación
# -----------------------------------------------------------------------------
process_deletion() {
    while IFS= read -r line; do
        echo "$line"
        if [[ $line == ":w:i:p:e:"* ]]; then
            # Limpiar todo el historial
            "$0" --wipe
            break
        elif [[ $line == ":b:a:r:"* ]]; then
            # Eliminar elementos seleccionados
            "$0" --delete
            break
        elif [ -n "$line" ]; then
            # Eliminar elemento individual
            cliphist delete <<< "$line"
            notify-send "Eliminado" "$line"
        fi
    done
    exit 0
}

# -----------------------------------------------------------------------------
# Procesamiento de Selecciones
# -----------------------------------------------------------------------------
process_selections() {
    mapfile -t lines
    total_lines=${#lines[@]}
    handle_special_commands "${lines[@]}"
    local output=""
    for ((i = 0; i < total_lines; i++)); do
        local line="${lines[$i]}"
        local decoded_line
        decoded_line="$(echo -e "$line\t" | cliphist decode)"
        if [ $i -lt $((total_lines - 1)) ]; then
            printf -v output '%s%s\n' "$output" "$decoded_line"
        else
            printf -v output '%s%s' "$output" "$decoded_line"
        fi
    done
    echo -n "$output"
}

# -----------------------------------------------------------------------------
# Manejo de Comandos Especiales
# -----------------------------------------------------------------------------
handle_special_commands() {
    local lines=("$@")
    case "${lines[0]}" in
        ":d:e:l:e:t:e:"*) exec "$0" --delete ;;
        ":w:i:p:e:"*) exec "$0" --wipe ;;
        ":b:a:r:"* | *":c:o:p:y:"*) exec "$0" --copy ;;
        ":f:a:v:"*) exec "$0" --favorites ;;
        ":i:m:g:") exec "$0" --image-history ;;
        ":o:p:t:"*) exec "$0" ;;
        ":o:c:r:"*) exec "$0" --scan-image ;;
    esac
}

# -----------------------------------------------------------------------------
# Verificación de Contenido (imágenes)
# -----------------------------------------------------------------------------
check_content() {
    local line
    read -r line
    if [[ $line == *"[[ binary data"* ]]; then
        # Datos binarios (imagen) en el portapapeles
        cliphist decode <<< "$line" | wl-copy
        local img_idx
        img_idx=$(awk -F '\t' '{print $1}' <<< "$line")
        local temp_preview="$XDG_RUNTIME_DIR/cliphist-preview_$img_idx"
        wl-paste > "$temp_preview"
        notify-send -a "Portapapeles:" "Vista previa: $img_idx" -i "$temp_preview" -t 2000
        return 1
    fi
}

# -----------------------------------------------------------------------------
# Configuración de Rofi
# -----------------------------------------------------------------------------
setup_rofi_config() {
    # Configuración de fuente
    local font_scale="$ROFI_CLIPHIST_SCALE"
    [[ $font_scale =~ ^[0-9]+$ ]] || font_scale=${ROFI_SCALE:-10}
    local font_name=${ROFI_CLIPHIST_FONT:-$ROFI_FONT}
    font_name=${font_name:-JetBrainsMono Nerd Font}
    font_override="* {font: \"${font_name:-JetBrainsMono Nerd Font} $font_scale\";}"

    # Configuración de bordes desde Hyprland
    local hypr_border=${hypr_border:-"$(hyprctl -j getoption decoration:rounding | jq '.int')"}
    local wind_border=$((hypr_border * 3 / 2))
    local elem_border=$((hypr_border == 0 ? 5 : hypr_border))
    
    # Posición de rofi (se puede personalizar)
    rofi_position=""  # Por defecto: centro
    
    local hypr_width=${hypr_width:-"$(hyprctl -j getoption general:border_size | jq '.int')"}
    r_override="window{border:${hypr_width}px;border-radius:${wind_border}px;}wallbox{border-radius:${elem_border}px;} element{border-radius:${elem_border}px;}"
}

# -----------------------------------------------------------------------------
# Gestión de Directorios para Favoritos
# -----------------------------------------------------------------------------
ensure_favorites_dir() {
    local dir
    dir=$(dirname "$favorites_file")
    [ -d "$dir" ] || mkdir -p "$dir"
}

# -----------------------------------------------------------------------------
# Preparar Favoritos para Visualización
# -----------------------------------------------------------------------------
prepare_favorites_for_display() {
    if [ ! -f "$favorites_file" ] || [ ! -s "$favorites_file" ]; then
        return 1
    fi
    mapfile -t favorites < "$favorites_file"
    decoded_lines=()
    for favorite in "${favorites[@]}"; do
        local decoded_favorite
        decoded_favorite=$(echo "$favorite" | base64 --decode)
        local single_line_favorite
        single_line_favorite=$(echo "$decoded_favorite" | tr '\n' ' ')
        decoded_lines+=("$single_line_favorite")
    done
    return 0
}

# -----------------------------------------------------------------------------
# Comandos de Cliphist
# -----------------------------------------------------------------------------
cliphist_cmd() {
    if [[ $CLIPHIST_IMAGE_HISTORY != true ]]; then
        # Modo texto: muestra favoritos primero, luego opciones, luego historial
        echo -e ":f:a:v:\t📌 Favoritos"
        echo -e ":o:p:t:\t⚙️ Opciones"
        cliphist list
    else
        # Modo imagen: usa script personalizado si existe
        if [ -f "${SCRIPT_DIR}/cliphist.image.py" ]; then
            CLIPHIST_IMAGE_ONLY=true "${SCRIPT_DIR}/cliphist.image.py"
        else
            echo -e ":f:a:v:\t📌 Favoritos"
            echo -e ":o:p:t:\t⚙️ Opciones"
            cliphist list
        fi
    fi
}

# -----------------------------------------------------------------------------
# Mostrar Historial
# -----------------------------------------------------------------------------
show_history() {
    local selected_item
    rofi_args=(" 📜 Historial..." -multi-select -i -display-columns 2 -selected-row 2)
    
    if [[ $CLIPHIST_IMAGE_HISTORY == true ]]; then
        # Configuración especial para historial de imágenes
        rofi_args=(" 🏞️ Historial de Imágenes | Alt+S para Escanear" \
            -display-columns 2 \
            -show-icons \
            -eh 3 \
            -theme-str 'listview { lines: 4; columns: 2; }' \
            -theme-str 'element { enabled: true; orientation: vertical; spacing: 0%; padding: 0%; cursor: pointer; background-color: transparent; text-color: @main-fg; horizontal-align: 0.5; }' \
            -theme-str 'element-text { enabled: false;}' \
            -theme-str 'element-icon {size: 8%; spacing: 0%; padding: 0%; cursor: inherit; background-color: transparent; }' \
            -theme-str 'element selected.normal { background-color: @select-bg; text-color: @select-fg; }')
    fi
    
    selected_item=$(cliphist_cmd | run_rofi "${rofi_args[@]}")
    echo "${?}"
    echo "$selected_item"
    [ -n "$selected_item" ] || exit 0
    handle_special_commands "${selected_item##*$'\n'}"
    
    if echo -e "$selected_item" | check_content; then
        process_selections <<< "$selected_item" | wl-copy
        paste_string "$@"
        # Elimina del historial después de copiar
        echo -e "$selected_item\t" | cliphist delete
    else
        paste_string "$@"
        exit 0
    fi
}

# -----------------------------------------------------------------------------
# Eliminar Elementos
# -----------------------------------------------------------------------------
delete_items() {
    local selected_item
    selected_item="$(cliphist list | run_rofi " 🗑️ Eliminar" -multi-select -i -display-columns 2)"
    handle_special_commands "${selected_item##*$'\n'}"
    process_deletion <<< "$selected_item"
}

# -----------------------------------------------------------------------------
# Ver Favoritos
# -----------------------------------------------------------------------------
view_favorites() {
    prepare_favorites_for_display || {
        notify-send "Sin favoritos."
        return
    }
    local selected_item
    selected_item=$(printf "%s\n" "${decoded_lines[@]}" | run_rofi "📌 Ver Favoritos") || exit 0
    if [ -n "$selected_item" ]; then
        handle_special_commands "${selected_item##*$'\n'}"
        local index
        index=$(printf "%s\n" "${decoded_lines[@]}" | grep -nxF "$selected_item" | cut -d: -f1)
        if [ -n "$index" ]; then
            local selected_encoded_favorite="${favorites[$((index - 1))]}"
            echo "$selected_encoded_favorite" | base64 --decode | wl-copy
            paste_string "$@"
            notify-send "Copiado al portapapeles."
        else
            notify-send "Error: Favorito no encontrado."
        fi
    fi
}

# -----------------------------------------------------------------------------
# Añadir a Favoritos
# -----------------------------------------------------------------------------
add_to_favorites() {
    ensure_favorites_dir
    local item
    item=$(cliphist list | run_rofi "➕ Añadir a Favoritos...") || exit 0
    if [ -n "$item" ]; then
        local full_item
        full_item=$(echo "$item" | cliphist decode)
        local encoded_item
        encoded_item=$(echo "$full_item" | base64 -w 0)
        if [ -f "$favorites_file" ] && grep -Fxq "$encoded_item" "$favorites_file"; then
            notify-send "El elemento ya está en favoritos."
        else
            echo "$encoded_item" >> "$favorites_file"
            notify-send "Añadido a favoritos."
        fi
    fi
}

# -----------------------------------------------------------------------------
# Eliminar de Favoritos
# -----------------------------------------------------------------------------
delete_from_favorites() {
    prepare_favorites_for_display || {
        notify-send "No hay favoritos para eliminar."
        return
    }
    local selected_favorite
    selected_favorite=$(printf "%s\n" "${decoded_lines[@]}" | run_rofi "➖ Eliminar de Favoritos...") || exit 0
    if [ -n "$selected_favorite" ]; then
        local index
        index=$(printf "%s\n" "${decoded_lines[@]}" | grep -nxF "$selected_favorite" | cut -d: -f1)
        if [ -n "$index" ]; then
            local selected_encoded_favorite="${favorites[$((index - 1))]}"
            if [ "$(wc -l < "$favorites_file")" -eq 1 ]; then
                : > "$favorites_file"
            else
                grep -vF -x "$selected_encoded_favorite" "$favorites_file" > "$favorites_file.tmp" && mv "$favorites_file.tmp" "$favorites_file"
            fi
            notify-send "Elemento eliminado de favoritos."
        else
            notify-send "Error: Favorito no encontrado."
        fi
    fi
}

# -----------------------------------------------------------------------------
# Limpiar Favoritos
# -----------------------------------------------------------------------------
clear_favorites() {
    if [ -f "$favorites_file" ] && [ -s "$favorites_file" ]; then
        local confirm
        confirm=$(echo -e "Yes\nNo" | run_rofi "☢️ ¿Limpiar todos los favoritos?") || exit 0
        if [ "$confirm" = "Yes" ]; then
            : > "$favorites_file"
            notify-send "Todos los favoritos han sido eliminados."
        fi
    else
        notify-send "No hay favoritos para eliminar."
    fi
}

# -----------------------------------------------------------------------------
# Gestionar Favoritos (Menú)
# -----------------------------------------------------------------------------
manage_favorites() {
    local manage_action
    manage_action=$(echo -e "Añadir a Favoritos\nEliminar de Favoritos\nLimpiar Todos" | run_rofi "📓 Gestionar Favoritos") || exit 0
    case "$manage_action" in
        "Añadir a Favoritos")
            add_to_favorites
            ;;
        "Eliminar de Favoritos")
            delete_from_favorites
            ;;
        "Limpiar Todos")
            clear_favorites
            ;;
        *)
            [ -n "$manage_action" ] || return 0
            echo "Acción inválida"
            exit 1
            ;;
    esac
}

# -----------------------------------------------------------------------------
# Limpiar Historial
# -----------------------------------------------------------------------------
clear_history() {
    local selected_item
    selected_item=$(echo -e "Yes\nNo" | run_rofi "☢️ ¿Limpiar historial del portapapeles?")
    handle_special_commands "${selected_item##*$'\n'}"
    if [ "$selected_item" = "Yes" ]; then
        cliphist wipe
        notify-send "Historial del portapapeles limpiado."
    fi
}

# -----------------------------------------------------------------------------
# Opciones del Menú Principal
# -----------------------------------------------------------------------------
main_menu_options() {
    cat <<- EOF
		Historial:::<sub>(Alt+C)</sub>
		Historial de Imágenes:::<sub>(Alt+V)</sub>
		Eliminar Elemento:::<sub>(Alt+D)</sub>
		Limpiar Historial:::<sub>(Alt+W)</sub>
		Ver Favoritos:::<sub>(Alt+N)</sub>
		Gestionar Favoritos:::<sub>(Alt+O)</sub>
	EOF
}

# -----------------------------------------------------------------------------
# Escanear Imagen (OCR)
# -----------------------------------------------------------------------------
ocr_scan() {
    # Verifica si existe el script de OCR
    if [ ! -f "${SCRIPT_DIR}/ocr.sh" ]; then
        notify-send "OCR no disponible" "El script ocr.sh no se encontró en $SCRIPT_DIR"
        exit 1
    fi
    
    source "${SCRIPT_DIR}/ocr.sh"
    
    local runtime_dir="${XDG_RUNTIME_DIR:-/run/user/${EUID}}/hypr"
    local image_path="${runtime_dir}/cliphist_ocr.png"
    local index
    
    # Obtiene la última imagen del historial
    if [ -f "${SCRIPT_DIR}/cliphist.image.py" ]; then
        index="$(CLIPHIST_IMAGE_ONLY=1 "${SCRIPT_DIR}/cliphist.image.py" | head -n1)"
    else
        notify-send "Error OCR" "No se encontró cliphist.image.py"
        exit 1
    fi
    
    [ -n "$index" ] || {
        notify-send "Error OCR" "No hay imágenes en el historial..." -r 9
        exit 1
    }
    
    mkdir -p "$runtime_dir"
    cliphist decode "$index" > "${image_path}"
    
    if [ ! -s "${image_path}" ]; then
        notify-send "Error OCR" "No hay datos de imagen en el portapapeles" -r 9
        exit 1
    fi
    
    echo "Escaneando ${image_path}"
    notify-send "OCR" "Escaneando imagen del portapapeles..." -i "${image_path}" -r 9
    ocr_extract "$image_path"
}

# -----------------------------------------------------------------------------
# Ejecutar Rofi
# -----------------------------------------------------------------------------
run_rofi() {
    local placeholder="$1"
    shift
    rofi -dmenu \
        -theme-str "entry { placeholder: \"$placeholder\";}" \
        -theme-str "$font_override" \
        -theme-str "$r_override" \
        -theme-str "$rofi_position" \
        -theme "$cliphist_style" \
        -kb-custom-1 "Alt+c" \
        -kb-custom-2 "Alt+d" \
        -kb-custom-3 "Alt+n" \
        -kb-custom-4 "Alt+w" \
        -kb-custom-5 "Alt+o" \
        -kb-custom-6 "Alt+v" \
        -kb-custom-7 "Alt+s" \
        "$@"
    local exit_code=$?
    if [ $exit_code -ne 0 ]; then
        case "$exit_code" in
            10) printf ":c:o:p:y:" ;;
            11) printf ":d:e:l:e:t:e:" ;;
            12) printf ":f:a:v:" ;;
            13) printf ":w:i:p:e:" ;;
            14) printf ":o:p:t:" ;;
            15) printf ":i:m:g:" ;;
            16) printf ":o:c:r:" ;;
        esac
    fi
}

# -----------------------------------------------------------------------------
# Función Principal
# -----------------------------------------------------------------------------
main() {
    setup_rofi_config
    
    # Procesar argumentos de línea de comandos
    ACTION=""
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --copy|-c)
                ACTION="copy"
                shift
                ;;
            --delete|-d)
                ACTION="delete"
                shift
                ;;
            --favorites|-f)
                ACTION="favorites"
                shift
                ;;
            --manage-fav|-mf)
                ACTION="manage_fav"
                shift
                ;;
            --wipe|-w)
                ACTION="wipe"
                shift
                ;;
            --image-history|-i)
                ACTION="image_history"
                shift
                ;;
            --scan-image|-sc)
                ACTION="ocr_image"
                shift
                ;;
            *)
                shift
                ;;
        esac
    done
    
    unset CLIPHIST_IMAGE_HISTORY  # Prevenir efectos secundarios
    
    if [ -z "$ACTION" ]; then
        # Sin argumentos, muestra menú principal
        local main_action
        main_action=$(
            main_menu_options | run_rofi "🔎 Opciones (Alt O)" \
                -display-column-separator ":::" \
                -display-columns 1,2 \
                -markup-rows
        )
        handle_special_commands "${main_action##*$'\n'}"
        
        main_action="${main_action%%:::*}"
        
        case "$main_action" in
            "Historial") ACTION=copy ;;
            "Historial de Imágenes") ACTION=image_history ;;
            "Eliminar Elemento") ACTION=delete ;;
            "Limpiar Historial") ACTION=wipe ;;
            "Ver Favoritos") ACTION=favorites ;;
            "Gestionar Favoritos") ACTION=manage_fav ;;
            *) exit 0 ;;
        esac
    fi
    
    # Ejecutar la acción
    case "$ACTION" in
        copy) show_history "$@" ;;
        delete) delete_items ;;
        favorites) view_favorites "$@" ;;
        manage_fav) manage_favorites ;;
        wipe) clear_history ;;
        image_history) CLIPHIST_IMAGE_HISTORY=true show_history "$@" ;;
        ocr_image) ocr_scan ;;
    esac
}

main "$@"
