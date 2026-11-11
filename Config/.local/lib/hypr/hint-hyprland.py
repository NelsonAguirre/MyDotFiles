#! /usr/bin/env python3
"""
================================================================================
Generador de Sugerencias de Atajos de Teclado para Hyprland
================================================================================
Este script extrae información de atajos de Hyprland y los formatea para
diferentes métodos de visualización (rofi, dmenu, markdown o JSON).

Uso:
    python3 hint-hyprland.py --format rofi     # Salida para menú rofi
    python3 hint-hyprland.py --format dmenu    # Salida para dmenu
    python3 hint-hyprland.py --format md       # Salida como markdown
    python3 hint-hyprland.py --format json     # Salida como JSON (por defecto)
    python3 hint-hyprland.py --show-unbind     # Mostrar atajos duplicados

Estructura de Datos:
    Cada atajo es un diccionario con estos campos:
    - dispatcher: El comando de Hyprland (exec, togglefloating, etc.)
    - arg: Argumento pasado al dispatcher
    - key: El nombre de la tecla
    - keycode: Código numérico de tecla (0 si es tecla con nombre)
    - modmask: Máscara de bits de teclas modificadoras (SUPER=64, ALT=8, CTRL=4, SHIFT=1)
    - description: Descripción legible (desde comentarios de configuración)
    - submap: Nombre del submapa si el atajo pertenece a uno
    - repeat: Si el atajo puede repetirse
    - catch_all: Si es un atajo de captura total (área de ratón, etc.)
    - has_description: Booleano que indica si se analizó la descripción

Dependencias:
    - hyprctl (utilidad de control de Hyprland)
    - Python 3.9+ (para str.removeprefix/removesuffix)
================================================================================
"""
import subprocess
import json
import argparse
import os
from collections import defaultdict
import time


def get_hyprctl_binds():
    """
    Obtiene todos los atajos de teclado de Hyprland usando 'hyprctl binds -j'.
    
    Retorna:
        list: Array de diccionarios de atajos desde Hyprland, o None si falló.
    
    Nota:
        Reintenta indefinidamente hasta que hyprctl tenga éxito (espera a que Hyprland esté listo).
        La salida JSON de hyprctl contiene todos los atajos configurados con sus
        propiedades (dispatcher, tecla, modificadores, descripción, etc.).
    """
    # Bucle de reintento - sigue intentando hasta que hyprctl devuelva datos válidos
    while True:
        try:
            # Ejecuta hyprctl para obtener atajos en formato JSON
            result = subprocess.run(
                ["hyprctl", "binds", "-j"], capture_output=True, text=True, check=True
            )
            # Espera código de retorno exitoso
            while result.returncode != 0:
                print("Esperando a que hyprctl se ejecute correctamente...")
                time.sleep(1)
                result = subprocess.run(
                    ["hyprctl", "binds", "-j"],
                    capture_output=True,
                    text=True,
                    check=True,
                )
            # Analiza salida JSON en lista de Python de diccionarios
            binds = json.loads(result.stdout)
            return binds
        except subprocess.CalledProcessError as e:
            # El comando hyprctl falló
            print(f"Error ejecutando hyprctl: {e}")
            return None
        except json.JSONDecodeError:
            # JSON inválido, reintenta después de un retraso
            time.sleep(1)


def parse_description(description):
    """
    Analiza una descripción de atajo para extraer encabezados jerárquicos.
    
    Formato de descripción en configuración de Hyprland:
        [Categoría|Subcategoría|Grupo|Elemento] Texto de descripción actual
    
    Argumentos:
        description: Cadena de descripción cruda desde configuración de Hyprland.
    
    Retorna:
        dict: Contiene 'header1' hasta 'header4' y 'description'.
              Los encabezados se usan para organizar atajos en el menú rofi.
    
    Ejemplo:
        Entrada:  "[Lanzar|Terminal] Abrir terminal"
        Salida: {header1: "Lanzar", header2: "Terminal", header3: "", 
                 header4: "", description: "Abrir terminal"}
    """
    # Verifica si la descripción tiene etiquetas de encabezado en formato [header1|header2|...]
    if description.startswith("[") and "] " in description:
        # Divide en primer "] " para separar encabezados de la descripción actual
        headers, main_description = description.split("] ", 1)
        # Elimina corchetes y divide por caracteres de tubería para encabezados jerárquicos
        headers = headers.strip("[").split("|")
    else:
        # Sin encabezados - asigna a categoría "Misc"
        headers = ["Misc", "", "", ""]
        main_description = description

    # Devuelve diccionario con hasta 4 niveles de encabezado más la descripción
    # Reemplaza corchetes escapados que podrían aparecer en los encabezados
    return {
        "header1": headers[0].replace("\\]", "]") if headers else "",
        "header2": headers[1].replace("\\]", "]") if len(headers) > 1 else "",
        "header3": headers[2].replace("\\]", "]") if len(headers) > 2 else "",
        "header4": headers[3].replace("\\]", "]") if len(headers) > 3 else "",
        "description": main_description,
    }


def map_dispatcher(dispatcher):
    """
    Mapea nombres de dispatchers de Hyprland a versiones más legibles.
    
    Argumentos:
        dispatcher: Nombre original del dispatcher desde Hyprland.
    
    Retorna:
        str: Nombre del dispatcher mapeado, o el original si no existe mapeo.
    
    Ejemplo:
        "exec" -> "execute"
    """
    dispatcher_map = {
        "exec": "execute",
        # Añadir más mapeos según sea necesario
    }
    return dispatcher_map.get(dispatcher, dispatcher)


def map_codeDisplay(keycode, key):
    """
    Convierte códigos numéricos de teclas a su representación en cadena.
    
    Hyprland usa códigos de teclas para algunas teclas (como teclado numérico).
    Esta función mapea esos códigos numéricos a nombres de teclas legibles.
    
    Argumentos:
        keycode: Código numérico desde hyprctl (0 si es tecla con nombre como "A", "Return").
        key: La cadena de nombre de tecla desde hyprctl.
    
    Retorna:
        str: Nombre de tecla (desde code_map, la tecla original, o el código de tecla).
    
    Nota:
        Código de tecla 0 significa que la tecla se identifica por nombre, no por código.
        Los códigos comunes de teclado numérico se mapean a KP_1 hasta KP_0.
    """
    # Si keycode es 0, la tecla ya tiene nombre (como "A", "Return")
    if keycode == 0:
        return key
    # Mapea códigos numéricos a nombres de teclas (principalmente teclas del teclado numérico)
    code_map = {
        61: "slash",
        87: "KP_1",
        88: "KP_2",
        89: "KP_3",
        83: "KP_4",
        84: "KP_5",
        85: "KP_6",
        79: "KP_7",
        80: "KP_8",
        81: "KP_9",
        90: "KP_0",
    }
    return code_map.get(keycode, key)


def map_modDisplay(modmask):
    """
    Convierte máscara de bits de teclas modificadoras a cadena legible.
    
    Hyprland usa una máscara de bits para representar teclas modificadoras:
        SUPER=64, HYPER=32, META=16, ALT=8, CTRL=4, CAPSLOCK=2, SHIFT=1
    
    Argumentos:
        modmask: Entero de máscara de bits desde hyprctl (ej., 68 = SUPER + CTRL).
    
    Retorna:
        str: Nombres de modificadores separados por espacios (ej., "SUPER CTRL") o "None".
    
    Ejemplo:
        modmask=68 (64+4) -> "SUPER CTRL"
        modmask=72 (64+8) -> "SUPER ALT"
    """
    modkey_map = {
        64: "SUPER",
        32: "HYPER",
        16: "META",
        8: "ALT",
        4: "CTRL",
        2: "CAPSLOCK",
        1: "SHIFT",
    }
    mod_display = []
    # Itera de mayor a menor para extraer modificadores correctamente
    for key, name in sorted(modkey_map.items(), reverse=True):
        if modmask >= key:
            modmask -= key
            mod_display.append(name)
    return " ".join(mod_display) if mod_display else "None"


def map_keyDisplay(key):
    """
    Mapea nombres de teclas especiales a términos más descriptivos.
    
    Algunas teclas en Hyprland tienen nombres crípticos (como gestos del touchpad).
    Esta función proporciona descripciones más legibles.
    
    Argumentos:
        key: Nombre original de la tecla desde Hyprland.
    
    Retorna:
        str: Nombre de tecla más descriptivo, o el original si no existe mapeo.
    """
    key_map = {
        "edge:r:d": "Deslizar borde derecho hacia abajo",
        "edge:r:l": "Deslizar borde derecho hacia izquierda",
        "edge:r:r": "Deslizar borde derecho hacia derecha",
    }
    return key_map.get(key, key)


def find_duplicated_binds(binds):
    """
    Encuentra atajos que tienen la misma combinación de modificador + tecla.
    
    Los atajos duplicados ocurren cuando dos comandos diferentes están vinculados
    a la misma combinación de teclas. Esto puede causar comportamientos inesperados.
    
    Argumentos:
        binds: Lista de diccionarios de atajos.
    
    Retorna:
        dict: Las claves son tuplas (mod_display, key_display), los valores son listas de atajos.
              Solo incluye entradas con más de un atajo.
    """
    # Agrupa atajos por su combinación de modificador + tecla
    bind_map = defaultdict(list)
    for bind in binds:
        key = (bind["mod_display"], bind["key_display"])
        bind_map[key].append(bind)

    # Filtra para solo incluir duplicados (más de un atajo para la misma tecla)
    duplicated_binds = {k: v for k, v in bind_map.items() if len(v) > 1}
    return duplicated_binds


def tabulate_binds(binds):
    """
    Crea una tabla ASCII formateada de todos los atajos.
    
    Argumentos:
        binds: Lista de diccionarios de atajos.
    
    Retorna:
        str: Tabla formateada con columnas para modificadores, teclas, dispatcher, args, descripción.
    
    Nota:
        Esto es principalmente para depuración o salida en terminal.
        Calcula anchos de columna dinámicos basados en el contenido.
    """
    headers = ["mod_display", "key_display", "Dispatcher", "Arg", "Description"]

    # Calcula anchos de columna basados en el contenido
    col_widths = [len(header) for header in headers]
    for bind in binds:
        col_widths[0] = max(col_widths[0], len(bind["mod_display"]))
        col_widths[1] = max(col_widths[1], len(bind["key_display"]))
        col_widths[2] = max(col_widths[2], len(bind["dispatcher"]))
        col_widths[3] = max(col_widths[3], len(bind["arg"]))
        col_widths[4] = max(col_widths[4], len(bind["description"]))

    # Crea componentes de la tabla
    separator = "+" + "+".join("-" * (width + 2) for width in col_widths) + "+"
    header_row = (
        "|"
        + "|".join(f" {header.ljust(width)} " for header, width in zip(headers, col_widths))
        + "|"
    )

    # Construye filas de la tabla
    rows = [separator, header_row, separator]
    for bind in binds:
        row = (
            "|"
            + "|".join(
                f" {str(bind[key]).ljust(width)} "
                for key, width in zip(
                    ["mod_display", "key_display", "dispatcher", "arg", "description"],
                    col_widths,
                )
            )
            + "|"
        )
        rows.append(row)
    rows.append(separator)

    return "\n".join(rows)


def generate_md(binds):
    """
    Genera un documento markdown con atajos organizados por encabezados.
    
    Crea una estructura jerárquica de markdown usando:
        ## header1
            ### header2
                #### header3
                    ##### header4
    
    Cada sección contiene una tabla con combinaciones de teclas y sus acciones.
    Las teclas se formatean usando etiquetas HTML <kbd> para mejor renderizado.
    
    Argumentos:
        binds: Lista de diccionarios de atajos.
    
    Retorna:
        str: Documento markdown completo con todos los atajos.
    """
    headers = ["Teclas", "Acción"]
    header_row = "| " + " | ".join(headers) + " |"
    separator_row = "| :--- | :--- |"

    # Agrupa atajos jerárquicamente por encabezados (hasta 4 niveles)
    # Usando defaultdicts anidados para agrupación limpia
    header_groups = defaultdict(lambda: defaultdict(lambda: defaultdict(lambda: defaultdict(list))))
    for bind in binds:
        header1 = bind.get("header1", "Default")
        header2 = bind.get("header2", "")
        header3 = bind.get("header3", "")
        header4 = bind.get("header4", "")
        header_groups[header1][header2][header3][header4].append(bind)

    # Construye salida markdown
    rows = []
    for header1, group1 in header_groups.items():
        rows.append(f"## {header1}")
        for header2, group2 in group1.items():
            if header2:
                rows.append(f"### {header2}")
            for header3, group3 in group2.items():
                if header3:
                    rows.append(f"#### {header3}")
                for header4, binds_list in group3.items():
                    if header4:
                        rows.append(f"##### {header4}")
                    rows.append(header_row)
                    rows.append(separator_row)
                    # Crea filas de tabla con teclas formateadas
                    for bind in binds_list:
                        keys = bind["mod_display"].split() + [bind["key_display"]]
                        formatted_keys = "<kbd>" + "</kbd> + <kbd>".join(keys) + "</kbd>"
                        action = bind["description"]
                        row = f"| {formatted_keys} | {action} |"
                        rows.append(row)
                    rows.append("")

    return "\n".join(rows)


def generate_dmenu(binds):
    """
    Genera salida formateada para dmenu (menú simple).
    
    Formato: "combinación_teclas ::: descripción ::: header1 ::: header2 ::: ..."
    El separador ":::" se usa para delimitar campos.
    
    Argumentos:
        binds: Lista de diccionarios de atajos.
    
    Retorna:
        str: Entradas separadas por nueva línea formateadas para dmenu.
    
    Nota:
        A diferencia de la salida rofi, esto no crea menús jerárquicos.
        Los encabezados se incluyen como campos adicionales después de la descripción.
    """
    dmenu_str = ""
    for bind in binds:
        # Limpia visualización de modificador y tecla (maneja None/vacío)
        mod_display = bind["mod_display"]
        if mod_display is None or mod_display == "None":
            mod_display = ""
        key_display = bind["key_display"]
        if key_display is None or key_display == "None":
            key_display = ""
        
        # Construye cadena de combinación de teclas
        keys = [mod_display] if mod_display else []
        if key_display:
            keys.append(key_display)
        formatted_keys = (
            " + ".join(keys).removeprefix(" + ").removesuffix(" + ")
        )  # elimina " + " inicial y final - AVISO: no funciona en python <3.9
        
        action = bind["description"]
        header1 = bind.get("header1", "")
        header2 = bind.get("header2", "")
        header3 = bind.get("header3", "")
        header4 = bind.get("header4", "")
        
        # Construye línea de salida con delimitadores :::
        dmenu_str += f"{formatted_keys} ::: {action} ::: {header1} ::: {header2} ::: {header3} ::: {header4}\n"
    return dmenu_str


def generate_rofi(binds):
    """
    Genera cadena para rofi con datos de atajos y encabezados.
    
    Crea una estructura de menú jerárquico para rofi, donde los atajos se organizan
    bajo encabezados desplegables. Los atajos catch_all se ocultan del menú.
    
    Argumentos:
        binds: Lista de diccionarios de atajos.
    
    Retorna:
        str: Cadena formateada para rofi con estructura jerárquica.
    
    Formato de salida:
        - Las líneas de encabezado tienen el formato: " Encabezado [metadatos]"
        - Las líneas de atajos tienen el formato: "teclas ::: dispatcher ::: arg ::: repeat ::: metadata"
        - Los separadores "━━━━━" dividen las secciones
    """
    rofi_str = ""
    groups = {}

    # Obtiene delimitador personalizado de variable de entorno, por defecto ">"
    delimiter = os.getenv("ROFI_KEYBIND_HINT_DELIMITER", ">")
    for bind in binds:
        # Oculta atajos catch_all del menú rofi (áreas de ratón, etc.)
        catch_all = bind.get("catch_all", False)
        if catch_all:
            continue

        displayed_keys = bind["displayed_keys"]
        description = bind["description"]
        dispatcher = bind["dispatcher"]
        arg = bind.get("hint_token", bind["arg"])
        header1 = bind.get("header1", "")
        header2 = bind.get("header2", "")
        header3 = bind.get("header3", "")
        header4 = bind.get("header4", "")
        header5 = bind.get("header5", "")
        submap = bind.get("submap", "")
        # Marca como repetible si el atajo tiene esa propiedad
        repeated = "repeat" if bind.get("repeat", False) else ""
        keycode = bind["keycode"]
        # Metadatos completos para referencia
        meta_data = f"{dispatcher} {arg} {repeated} {keycode} {header1} {header2} {header3} {header4} {header5} {submap} {displayed_keys}"

        # Formato visual para mostrar en rofi
        displayed_rofi_keys = f"{displayed_keys:<20} {delimiter:<5} {description}"

        # Crea estructura de diccionario anidado para jerarquía
        if header1 not in groups:
            groups[header1] = {}
        if header2 not in groups[header1]:
            groups[header1][header2] = {}
        if header3 not in groups[header1][header2]:
            groups[header1][header2][header3] = {}
        if header4 not in groups[header1][header2][header3]:
            groups[header1][header2][header3][header4] = {}
        if header5 not in groups[header1][header2][header3][header4]:
            groups[header1][header2][header3][header4][header5] = []

        groups[header1][header2][header3][header4][header5].append(
            f"{displayed_rofi_keys} ::: {dispatcher} ::: {arg} ::: {repeated} ::: {meta_data}"
        )

        def format_group(headers, level=0, parent_meta_data=""):
            nonlocal rofi_str
            # Determina prefijo según nivel de jerarquía
            if level == 0:
                prefix = ""
            elif level == 1:
                prefix = ""  # Flecha indicadora de submenú
            else:
                prefix = " " * (level - 1) + ""

            suffix = f"[{parent_meta_data}]" if parent_meta_data else ""

            for header, subgroups in headers.items():
                current_meta_data = f"{header}{suffix}".strip(" <")
                if header:
                    # Línea de encabezado de sección
                    rofi_str += f"{prefix} {header}  {suffix:>20} ::: ::: {current_meta_data}\n"
                if isinstance(subgroups, dict):
                    # Recursivamente formatea subgrupos
                    format_group(subgroups, level + 1, current_meta_data)
                else:
                    # Líneas de atajos en este nivel
                    for binding in subgroups:
                        rofi_str += f"{binding} ::: ::: {current_meta_data}\n"
                    # Separador visual entre secciones
                    rofi_str += f"━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━ ::: ::: {current_meta_data}\n"

    format_group(groups)
    return rofi_str


def expand_meta_data(binds_data):
    """
    Expande y enriquece los metadatos de los atajos.
    
    Esta función realiza dos pasadas:
    1. Primera pasada: Recopila teclas de submapas y analiza descripciones
    2. Segunda pasada: Actualiza atajos con información de submapas
    
    Procesa:
    - Descripciones con encabezados jerárquicos
    - Mapeo de códigos de teclas y modificadores
    - Información de submapas (teclas de activación)
    - Formateo de teclas para visualización
    
    Argumentos:
        binds_data: Lista de diccionarios de atajos a procesar.
    """
    submap_keys = {}

    # Primera pasada: recopila teclas de submapas y analiza descripciones
    for bind in binds_data:
        bind["hint_token"] = f'{bind["modmask"]}:{bind["key"]}'
        if bind.get("has_description", False):
            # Analiza descripción para extraer encabezados
            parsed_description = parse_description(bind["description"])
            bind.update(parsed_description)
        else:
            # Sin descripción analizada, genera una genérica
            bind["description"] = f"{map_dispatcher(bind['dispatcher'])} {bind['arg']}"
            bind.update({"header1": "Misc", "header2": "", "header3": "", "header4": ""})
        
        # Mapea códigos de teclas y modificadores a nombres legibles
        bind["key"] = map_codeDisplay(bind["keycode"], bind["key"])
        bind["key_display"] = map_keyDisplay(bind["key"])
        bind["mod_display"] = map_modDisplay(bind["modmask"])

        # Maneja submapas - guarda la tecla que activa cada submapa
        if bind["dispatcher"] == "submap":
            submap_name = bind["arg"]
            submap_keys[submap_name] = {
                "mod_display": bind["mod_display"],
                "key_display": bind["key_display"],
            }

    # Segunda pasada: actualiza atajos con teclas de submapas
    for bind in binds_data:
        submap = bind.get("submap", "")
        mod_display = bind["mod_display"]
        if mod_display is None or mod_display == "None":
            mod_display = ""
        key_display = bind["key_display"]
        if key_display is None or key_display == "None":
            key_display = ""
        
        # Construye cadena de teclas formateada
        keys = [mod_display] if mod_display else []
        if key_display:
            keys.append(key_display)
        formatted_keys = (
            " + ".join(keys).removeprefix(" + ").removesuffix(" + ")
        )  # elimina " + " inicial y final - AVISO: no funciona en python <3.9

        # Si el atajo pertenece a un submapa, prefija con la tecla de activación
        if submap in submap_keys:
            submap_mod_display = submap_keys[submap]["mod_display"]
            submap_key_display = submap_keys[submap]["key_display"]
            bind["submap_mod"] = submap_mod_display
            bind["submap_key"] = submap_key_display
            bind["displayed_keys"] = (
                f"{submap_mod_display} + {submap_key_display} + " if submap_mod_display else ""
            ) + f"{formatted_keys}"
            # Añade el nombre del submapa a la descripción
            bind["description"] = f"[{submap}] {bind['description']}"
        else:
            # Atajo normal sin submapa
            bind["submap_mod"] = ""
            bind["submap_key"] = ""
            bind["displayed_keys"] = formatted_keys


if __name__ == "__main__":
    # Configuración del parser de argumentos de línea de comandos
    parser = argparse.ArgumentParser(description="Script de sugerencias de atajos para Hyprland")
    parser.add_argument("--show-unbind", action="store_true", help="Mostrar atajos duplicados")
    parser.add_argument(
        "--format",
        choices=["json", "md", "dmenu", "rofi"],
        default="json",
        help="Formato de salida",
    )
    args = parser.parse_args()
    
    # Obtiene atajos de Hyprland
    binds_data = get_hyprctl_binds()
    if binds_data:
        # Expande metadatos antes de generar salida
        expand_meta_data(binds_data)
        
        # Genera salida según formato solicitado
        if args.show_unbind:
            duplicated_binds = find_duplicated_binds(binds_data)
            for (mod_display, key_display), binds in duplicated_binds.items():
                print(f"unbind = {mod_display} , {key_display}")
        elif args.format == "json":
            print(json.dumps(binds_data, indent=4, ensure_ascii=False))
        elif args.format == "md":
            print(generate_md(binds_data))
        elif args.format == "dmenu":
            print(generate_dmenu(binds_data))
        elif args.format == "rofi":
            print(generate_rofi(binds_data))
