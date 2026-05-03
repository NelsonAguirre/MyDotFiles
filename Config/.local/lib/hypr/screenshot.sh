#!/usr/bin/env bash
# =============================================================================
# Screenshot - Captura de Pantalla con Grimblast y Herramientas de Anotación
# =============================================================================
# Este script permite tomar capturas de pantalla usando grimblast
# (basado en grim) con opciones de anotación y OCR.
#
# Uso:
#   screenshot.sh p       - Capturar pantalla completa
#   screenshot.sh s       - Seleccionar área o ventana
#   screenshot.sh sf      - Seleccionar área con pantalla congelada
#   screenshot.sh m       - Capturar monitor enfocado
#   screenshot.sh sc      - Captura + OCR (extraer texto)
#   screenshot.sh sq      - Captura + Escanear código QR
#
# Funcionalidades:
#   - Múltiples modos de captura (pantalla, área, monitor)
#   - Anotación con Swappy o Satty
#   - OCR: Extrae texto de la imagen usando Tesseract
#   - Escaneo de códigos QR
#   - Comandos pre/post captura personalizables
#
# Dependencias: grimblast (grim), swappy/satty, tesseract (opcinal), zbar (opcinal)
#
# Variables de entorno (definir en env_vars.conf):
#   XDG_PICTURES_DIR           - Directorio de imágenes (por defecto: ~/Pictures)
#   SCREENSHOT_ANNOTATION_TOOL   - Herramienta de anotación (swappy/satty)
#   SCREENSHOT_ANNOTATION_ENABLED - Habilitar anotación (true/false)
#   SCREENSHOT_ANNOTATION_ARGS    - Argumentos adicionales para anotación
#   SCREENSHOT_OCR_TESSERACT_LANGUAGES - Idiomas para OCR (ej: "eng spa")
#   SCREENSHOT_POST_COMMAND       - Comandos tras captura (array)
#   SCREENSHOT_PRE_COMMAND        - Comandos antes de captura (array)
# =============================================================================

# -----------------------------------------------------------------------------
# Funciones de Ayuda y Uso
# -----------------------------------------------------------------------------
USAGE() {
    cat <<-"USAGE"
	
	Uso: $(basename "$0") [opción]
	
	Opciones:
		p	Capturar pantalla completa
		s	Seleccionar área o ventana
		sf	Seleccionar área con pantalla congelada
		m	Capturar monitor enfocado
		sc	Usar Tesseract para escanear imagen y copiar texto al portapapeles
		sq	Escanear código QR de la captura
	
	USAGE
}

# -----------------------------------------------------------------------------
# Configuración de Comandos Pre/Post Captura
# -----------------------------------------------------------------------------
# Estos arrays permiten ejecutar comandos antes o después de la captura
SCREENSHOT_POST_COMMAND+=()
SCREENSHOT_PRE_COMMAND+=()

pre_cmd() {
    # Ejecuta todos los comandos en SCREENSHOT_PRE_COMMAND
    for cmd in "${SCREENSHOT_PRE_COMMAND[@]}"; do
        eval "$cmd"
    done
    # Al salir, ejecuta post_cmd
    trap 'post_cmd' EXIT
}

post_cmd() {
    # Ejecuta todos los comandos en SCREENSHOT_POST_COMMAND
    for cmd in "${SCREENSHOT_POST_COMMAND[@]}"; do
        eval "$cmd"
    done
}

# -----------------------------------------------------------------------------
# Configuración de Rutas y Archivos
# -----------------------------------------------------------------------------
# Directorio temporal para la captura
temp_screenshot="${XDG_RUNTIME_DIR:-/tmp}/screenshot.png"

# Directorio de imágenes (por defecto: ~/Pictures/Screenshots)
if [ -z "$XDG_PICTURES_DIR" ]; then
    XDG_PICTURES_DIR="$HOME/Pictures"
fi

# Directorio donde guardar capturas
confDir="${XDG_CONFIG_HOME:-$HOME/.config}"
save_dir="${2:-$XDG_PICTURES_DIR/Screenshots}"
save_file=$(date +'%y%m%d_%H%M%S_screenshot.png')

# -----------------------------------------------------------------------------
# Configuración de Herramienta de Anotación
# -----------------------------------------------------------------------------
annotation_tool="${SCREENSHOT_ANNOTATION_TOOL}"

# Argumentos para la herramienta de anotación
annotation_args=("-o" "$save_dir/$save_file" "-f" "$temp_screenshot")

# Si no se especifica herramienta, detecta automáticamente
if [[ -z $annotation_tool ]]; then
    if command -v swappy &> /dev/null; then
        annotation_tool="swappy"
    elif command -v satty &> /dev/null; then
        annotation_tool="satty"
    fi
fi

# Configuración de Swappy
if [[ $annotation_tool == "swappy" ]]; then
    swpy_dir="$confDir/swappy"
    mkdir -p "$swpy_dir"
    # Crea archivo de configuración para Swappy
    echo -e "[Default]\nsave_dir=$save_dir\nsave_filename_format=$save_file" > "$swpy_dir"/config
fi

# Configuración de Satty
if [[ $annotation_tool == "satty" ]]; then
    # Satty puede copiar al portapapeles automáticamente
    annotation_args+=("--copy-command" "wl-copy")
fi

# Agrega argumentos personalizados si existen
[[ -n ${SCREENSHOT_ANNOTATION_ARGS[*]} ]] && annotation_args+=("${SCREENSHOT_ANNOTATION_ARGS[@]}")

# -----------------------------------------------------------------------------
# Función: Tomar Captura de Pantalla
# -----------------------------------------------------------------------------
take_screenshot() {
    local mode=$1
    shift
    local extra_args=("$@")
    
    # Ejecuta grimblast para tomar la captura
    if grimblast "${extra_args[@]}" copysave "$mode" "$temp_screenshot"; then
        # Verifica si la anotación está habilitada
        [[ ${SCREENSHOT_ANNOTATION_ENABLED} == false ]] && return 0
        
        # Abre herramienta de anotación
        if ! "$annotation_tool" "${annotation_args[@]}"; then
            notify-send -a "Alerta" "Error al abrir herramienta de anotación" -i "dialog-error" -u normal
            return 1
        fi
    else
        notify-send -a "Alerta" "Error al tomar captura" -i "dialog-error" -u normal
        return 1
    fi
}

# -----------------------------------------------------------------------------
# Función: Captura con OCR (Reconocimiento de Texto)
# -----------------------------------------------------------------------------
ocr_screenshot() {
    local mode=$1
    shift
    local extra_args=("$@")
    
    # Toma la captura
    if grimblast "${extra_args[@]}" copysave "$mode" "$temp_screenshot"; then
        # Carga configuración de OCR
        local ocr_script="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/ocr.sh"
        
        if [ -f "$ocr_script" ]; then
            source "$ocr_script"
            echo "Realizando OCR en $temp_screenshot"
            notify-send "OCR" "Procesando imagen..." -i "document-scan" -u normal
            
            if ! ocr_extract "$temp_screenshot"; then
                notify-send -a "Alerta" "Error en extracción OCR" -i "dialog-error" -u normal
                return 1
            fi
        else:
            notify-send -a "Alerta" "ocr.sh no encontrado" -i "dialog-error" -u normal
            return 1
        fi
    else:
        notify-send -a "Alerta" "Error al tomar captura para OCR" -i "dialog-error" -u normal
        return 1
    fi
}

# -----------------------------------------------------------------------------
# Función: Captura con Escaneo QR
# -----------------------------------------------------------------------------
qr_screenshot() {
    local mode=$1
    shift
    local extra_args=("$@")
    
    if grimblast "${extra_args[@]}" copysave "$mode" "$temp_screenshot"; then
        # Carga script de QR
        local qr_script="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/qr.sh"
        
        if [ -f "$qr_script" ]; then
            source "$qr_script"
            echo "Escaneando QR en $temp_screenshot"
            notify-send "QR Scan" "Procesando imagen..." -i "document-scan" -u normal
            
            if ! qr_extract "$temp_screenshot"; then
                notify-send -a "Alerta" "Error extrayendo QR" -i "dialog-error" -u normal
                return 1
            fi
        else:
            notify-send -a "Alerta" "qr.sh no encontrado" -i "dialog-error" -u normal
            return 1
        fi
    else:
        notify-send -a "Alerta" "Error al tomar captura para QR" -i "dialog-error" -u normal
        return 1
    fi
}

# -----------------------------------------------------------------------------
# Función: Captura con Escaneo QR
# -----------------------------------------------------------------------------
qr_screenshot() {
    local mode=$1
    shift
    local extra_args=("$@")
    
    if grimblast "${extra_args[@]}" copysave "$mode" "$temp_screenshot"; then
        # Carga script de QR
        local qr_script="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/qr.sh"
        
        if [ -f "$qr_script" ]; then
            source "$qr_script"
            echo "Escaneando QR en $temp_screenshot"
            notify-send "QR Scan" "Procesando imagen..." -i "document-scan" -u normal
            
             if ! qr_extract "$temp_screenshot"; then
                 notify-send -a "Alerta" "Error extrayendo QR" -i "dialog-error" -u normal
                 return 1
             fi
         else
             notify-send -a "Alerta" "qr.sh no encontrado" -i "dialog-error" -u normal
             return 1
         fi
     else
        notify-send -a "Alerta" "Error al tomar captura para QR" -e -i "dialog-error"
        return 1
    fi
}

# -----------------------------------------------------------------------------
# Ejecución Principal
# -----------------------------------------------------------------------------
# Crea directorio si no existe
mkdir -p "$save_dir"

# Ejecuta comandos pre-captura
pre_cmd

# Procesa argumento de línea de comandos
case $1 in
    p) take_screenshot "screen" ;;
    s) take_screenshot "area" ;;
    sf) take_screenshot "area" "--freeze" ;;
    m) take_screenshot "output" ;;
    sc) ocr_screenshot "area" "--freeze" ;;
    sq) qr_screenshot "area" "--freeze" ;;
    *) USAGE ;;
esac

# Limpieza: elimina archivo temporal
[ -f "$temp_screenshot" ] && rm "$temp_screenshot"

# Notifica si se guardó la captura
if [ -f "$save_dir/$save_file" ]; then
    notify-send -u normal -a "Alerta" -i "$save_dir/$save_file" "Guardado en $save_dir"
fi
