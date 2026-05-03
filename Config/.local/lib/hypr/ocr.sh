#!/usr/bin/env bash
# =============================================================================
# OCR Extract - Extrae texto de imágenes usando Tesseract
# =============================================================================
# Este script utiliza Tesseract OCR para extraer texto de una imagen
# y lo copia al portapapeles (wl-copy).
#
# Uso:
#   source ocr.sh
#   ocr_extract /ruta/a/imagen.png
#
# Dependencias: tesseract, wl-copy, pkg_installed (función opcional)
#
# Variables de entorno:
#   SCREENSHOT_OCR_TESSERACT_LANGUAGES - Idiomas para OCR (ej: "eng spa")
# =============================================================================

ocr_extract() {
    local image_path="$1"
    
    # Configuración de idiomas para Tesseract
    local tesseract_default_language="eng"
    local tesseract_languages=("${SCREENSHOT_OCR_TESSERACT_LANGUAGES[@]:-${tesseract_default_language[@]}}")
    
    # Añade OSD (Orientation and Script Detection) para mejor detección
    tesseract_languages+=("osd")
    
    # Paquetes necesarios (formato: tesseract-data-idioma)
    local tesseract_package_prefix="tesseract-data-"
    local tesseract_packages=("${tesseract_languages[@]/#/$tesseract_package_prefix}")
    tesseract_packages+=("tesseract")
    
    echo "Idiomas OCR: ${tesseract_languages[@]}"
    echo "Paquetes requeridos: ${tesseract_packages[@]}"
    
    # Verifica que estén instalados los paquetes (si existe la función pkg_installed)
    if declare -f pkg_installed > /dev/null; then
        for pkg in "${tesseract_packages[@]}"; do
            if ! pkg_installed "$pkg"; then
                notify-send -a "Alerta" "$(echo -e "OCR: paquete no instalado\n $pkg")" -e -i "dialog-error"
                return 1
            fi
        done
    else
        # Verificación simple: busca el binario de tesseract
        if ! command -v tesseract &> /dev/null; then
            notify-send -a "Alerta" "OCR: tesseract no está instalado" -e -i "dialog-error"
            return 1
        fi
    fi
    
    # Prepara lista de idiomas separada por +
    local tesseract_languages_prepared=$(
        IFS=+
        echo "${tesseract_languages[*]}"
    )
    
    # Ejecuta Tesseract OCR
    # --psm 6: Asume una sola columna uniforme de texto
    # --oem 3: Usa el motor LSTM por defecto
    local tesseract_output=$(
        tesseract \
            --psm 6 \
            --oem 3 \
            -l "${tesseract_languages_prepared}" \
            "${image_path}" \
            stdout 2> /dev/null
    )
    
    # Copia resultado al portapapeles
    printf "%s" "$tesseract_output" | wl-copy
    
    # Notifica resultado
    notify-send -a "OCR" "$(echo -e "OCR: ${#tesseract_output} símbolos reconocidos\n\nIdiomas: ${tesseract_languages[@]/#/'\n '}")" -i "$image_path" -e -r 9
}
