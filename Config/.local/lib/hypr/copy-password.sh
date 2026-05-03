#!/usr/bin/env bash
# =============================================================================
# Copy Password - Gestión de Contraseñas con Pass y Rofi
# =============================================================================
# Este script permite gestionar y copiar contraseñas almacenadas en
# Password Store (pass) usando una interfaz de rofi.
#
# Funcionalidades:
#   - Listar todas las contraseñas almacenadas
#   - Copiar contraseña al portapapeles
#   - Copiar usuario + contraseña
#   - Copiar códigos OTP (One-Time Password)
#   - Soporte para archivos comprimidos (.tar) excluidos
#
# Dependencias: pass, rofi, wl-copy (o xclip en X11), notify-send
#
# Variables de entorno (definir en env_vars.conf):
#   PASSWORD_STORE_DIR    - Directorio de Password Store (por defecto: ~/.password-store)
#   PASSWORD_STORE_CLIP_TIME - Tiempo en seg. antes de limpiar portapapeles (por defecto: 8)
#   ROFI_FONT              - Fuente para rofi (por defecto: JetBrainsMono Nerd Font)
#   ROFI_CLIPHIST_STYLE    - Tema de rofi (por defecto: clipboard)
# =============================================================================

# -----------------------------------------------------------------------------
# Configuración de Rutas
# -----------------------------------------------------------------------------
# Directorio personal del usuario
personal_home="$HOME/"

# Directorio de Password Store
PASSWORD_STORE_DIR="${PASSWORD_STORE_DIR:-$personal_home.password-store}"
path_pass="$PASSWORD_STORE_DIR"

# Tiempo que la contraseña permanece en el portapapeles (segundos)
export PASSWORD_STORE_CLIP_TIME="${PASSWORD_STORE_CLIP_TIME:-8}"

# Tiempo entre copiados (para secuencias usuario+pass)
time_per_copy=4

# -----------------------------------------------------------------------------
# Abrir almacén de contraseñas (si está encriptado)
# -----------------------------------------------------------------------------
PASSWORD_STORE_DIR="$path_pass" pass open
sleep 3

# -----------------------------------------------------------------------------
# Listar contraseñas (excluyendo archivos .tar temporales)
# -----------------------------------------------------------------------------
# Busca archivos .gpg, elimina la ruta base, cambia / por -, elimina extensión .gpg
list_pass="$(find "$path_pass" -type f -name "*[^tar].gpg" | \
    sed "s/\/home\/$(whoami)\/.password-store\///g" | \
    sed 's/.gpg//')"

# Verifica que haya contraseñas disponibles
if [ "$(echo "$list_pass" | wc -l)" -gt 1 ]; then
    
    # -------------------------------------------------------------------------
    # Seleccionar contraseña con Rofi
    # -------------------------------------------------------------------------
    # Cambia guiones por barras para mostrar ruta original
    selection="$(echo -e "${list_pass//\//-}" | \
        rofi -dmenu \
            -theme-str "listview {columns: 9;}" \
            -theme-str "* {font: \"${ROFI_FONT:-JetBrainsMono Nerd Font} 12\";}" \
            -theme "${ROFI_CLIPHIST_STYLE:-clipboard}" \
            -matching fuzzy \
            -no-custom)"
    
    # Restaura barras en la selección
    selection="${selection//-/\/}"
    selection="$selection"
    
    # -------------------------------------------------------------------------
    # Menú de opciones para la contraseña seleccionada
    # -------------------------------------------------------------------------
    case "$selection" in
        *pass)
            # Opciones base: Copiar contraseña, Usuario+Contraseña
            options="Pass\nUser+Pass\n"
            
            # Verifica si tiene OTP (archivo otp.gpg)
            if [ -n "$(find "$path_pass/${selection%pass*}$(echo "${selection##*pass}")" -type f -name "otp.gpg")" ]; then
                options+="Pass+OTP\nU+P+O"
            fi
            
            option="$(echo -e "$options" | \
                rofi -dmenu \
                    -theme-str "listview {columns: 9;}" \
                    -theme-str "* {font: \"${ROFI_FONT:-JetBrainsMono Nerd Font} 12\";}" \
                    -theme "${ROFI_CLIPHIST_STYLE:-clipboard}" \
                    -matching fuzzy \
                    -no-custom)"
            
            case "$option" in
                "Pass")
                    pass -c "$selection"
                    notify-send "Copiar Contraseña" "Contraseña copiada al portapapeles" -u normal
                    ;;
                "User+Pass")
                    # Copia usuario primero (campo 2 en pass)
                    pass -c2 "$selection"
                    notify-send "Copiar Contraseña" "Usuario copiado al portapapeles" -u normal
                    sleep $time_per_copy
                    # Luego copia contraseña
                    pass -c "$selection"
                    notify-send "Copiar Contraseña" "Contraseña copiada al portapapeles" -u normal
                    ;;
                "Pass+OTP")
                    pass -c "$selection"
                    notify-send "Copiar Contraseña" "Contraseña copiada al portapapeles" -u normal
                    sleep $time_per_copy
                    pass otp -c "${selection/pass/otp}"
                    notify-send "Copiar Contraseña" "Código OTP copiado al portapapeles" -u normal
                    ;;
                "U+P+O")
                    pass -c2 "$selection"
                    notify-send "Copiar Contraseña" "Usuario copiado al portapapeles" -u normal
                    sleep $time_per_copy
                    pass -c "$selection"
                    notify-send "Copiar Contraseña" "Contraseña copiada al portapapeles" -u normal
                    sleep $time_per_copy
                    pass otp -c "${selection/pass/otp}"
                    notify-send "Copiar Contraseña" "Código OTP copiado al portapapeles" -u normal
                    ;;
            esac
            ;;
        *otp)
            # Copiar solo código OTP
            echo -e "$list_pass" | grep "$selection"
            pass otp -c "$selection"
            notify-send "Copiar Contraseña" "Código OTP copiado al portapapeles" -u normal
            ;;
        *)
            # Copiar contraseña directamente
            pass -c "$selection"
            notify-send "Copiar Contraseña" "Contraseña copiada al portapapeles" -u normal
            ;;
    esac
    
    # Cerrar almacén de contraseñas
    pass close &>/dev/null
    exit 0
else
    # No hay contraseñas disponibles
    notify-send "Error" "No se encontraron contraseñas en $path_pass" -u critical
    exit 1
fi
