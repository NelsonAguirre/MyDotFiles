#!/bin/bash
# Prepara directorios y ejecuta stow para Config/
# Crea solo el directorio principal de cada programa, evitando symlinks de carpetas enteras

set -e

config_dir="Config"
target_dir="$HOME"

echo "🔧 Creando directorios principales de Config/ en ~..."

if [ ! -d "$config_dir" ]; then
    echo "    ⚠️  No se encontró el directorio $config_dir"
    exit 1
fi

# Función para procesar un directorio y crear sus hijos directos en el destino
process_directory() {
    local src_base="$1"
    local dst_base="$2"
    
    if [ ! -d "$src_base" ]; then
        return
    fi
    
    # Procesar cada elemento de primer nivel en el directorio fuente
    for item in "$src_base"/*; do
        [ ! -e "$item" ] && continue
        
        item_name=$(basename "$item")
        target_path="$dst_base/$item_name"
        
        # Solo procesar directorios (no archivos)
        if [ -d "$item" ]; then
            # Si existe un symlink previo, eliminarlo
            if [ -L "$target_path" ]; then
                echo "    🔗 Eliminando symlink previo: ~/${target_path#$HOME/}"
                rm "$target_path"
            fi
            
            # Crear directorio real si no existe
            if [ ! -d "$target_path" ]; then
                mkdir -p "$target_path"
                echo "    📁 ~/${target_path#$HOME/}"
            fi
        fi
    done
}

# Procesar directorios de primer nivel en Config/ (ej: .ssh, .oh-my-zsh, .config)
process_directory "$config_dir" "$target_dir"

# Procesar directorios dentro de Config/.config/ (ej: gtk-3.0, kitty, etc.)
process_directory "$config_dir/.config" "$target_dir/.config"

echo "    ✔️  Directorios principales creados"

echo "📦 Ejecutando stow para enlazar archivos..."
stow -t ~ Config

echo "✅ Stow completado. Los archivos están enlazados, las carpetas son directorios reales."
