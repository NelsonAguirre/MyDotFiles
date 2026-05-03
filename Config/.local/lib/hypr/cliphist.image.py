#! /usr/bin/env python3
"""
================================================================================
Cliphist Image Helper - Extrae imágenes del historial de portapapeles
================================================================================
Este script extrae imágenes del historial de cliphist (wl-clipboard) y las
guarda temporalmente para ser mostradas en rofi con iconos.

Uso:
    python3 cliphist.image.py
    
Formato de salida:
    Cada línea: "{indice} {tipo_imagen}\0icon\x1f{ruta_imagen}"
    Esto permite que rofi muestre la imagen como ícono

Dependencias: cliphist (wl-clipboard), Python 3
================================================================================

import os
import subprocess
import re


# Directorio temporal para guardar imágenes extraídas
tmp_dir = os.getenv("XDG_RUNTIME_DIR", "/tmp")
tmp_dir = os.path.join(tmp_dir, "hypr", "cliphist")

# Expresión regular para detectar líneas con imágenes
# Formato esperado: "{indice} [[ binary data: image/jpeg ]]" o similar
prog = re.compile(r"^([0-9]+)\s(\[\[\s)?binary.*(jpg|jpeg|png|bmp)")

def decode_and_save_image(grp):
    """
    Extrae y guarda una imagen del historial de cliphist.
    
    Argumentos:
        grp: Tupla con (indice, grupo_vacio, extensión)
    
    Retorna:
        str: Ruta al archivo de imagen guardado
    """
    img_path = os.path.join(tmp_dir, f"{grp[0]}.{grp[2]}")
    # Solo decodifica si no existe ya (evita reprocesamiento)
    if not os.path.exists(img_path):
        proc = subprocess.run(["cliphist", "decode", grp[0]], capture_output=True, check=True)
        with open(img_path, "wb") as img_file:
            img_file.write(proc.stdout)
    return img_path

def main():
    """Función principal: procesa historial y extrae imágenes."""
    # Crea directorio temporal si no existe
    os.makedirs(tmp_dir, exist_ok=True)
    
    # Obtiene lista del historial de cliphist
    result = subprocess.run(["cliphist", "list"], capture_output=True, text=True, check=True)
    lines = result.stdout.splitlines()
    
    for line in lines:
        # Omite líneas de meta etiquetas HTML
        if re.match(r"^[0-9]+\s<meta http-equiv=", line):
            continue
        
        match = prog.match(line)
        if match:
            # Es una imagen: extrae y muestra con ruta de icono
            grp = match.groups()
            img_path = decode_and_save_image(grp)
            print(f"{line}\0icon\x1f{img_path}")
        else:
            # No es imagen: usa un icono genérico de imagen
            # Busca un icono de imagen en el sistema
            img_path = os.getenv("XDG_CACHE_HOME", os.path.expanduser("~/.cache"))
            img_path = os.path.join(img_path, "hypr", "icons", "image-placeholder.svg")
            # Si no existe el placeholder, solo muestra la línea
            if os.path.exists(img_path):
                print(f"{line}\0icon\x1f{img_path}")
            else:
                print(line)


if __name__ == "__main__":
    main()
