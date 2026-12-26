#!/usr/bin/env python3
"""El paquete de Forja: el cajón Forja con sus iconos y sus extensiones (Extensiones/Git, Inferencia, Sprites, Mapas, Escenas...), y el .lha. dashc
y dashgit no van dentro: son de Dash.

    python3 tools/paquete.py 0.1 [DASH_DIR] [FRAGUA_DIR]   →  build/paquete/Forja/...  y  build/forja-0.1.lha

Compila src/main.dash con el ./dash de DASH_DIR (por defecto ~/Projects/FreeMEMLang). Los iconos son .info
clásicos de 4 colores (tools/iconos_wb.py, el generador de Tachyon). El lha de 68k (/opt/amiga/bin/lha) guarda
bien los atributos y los nombres en Latin-1.

Junto a la extensión Escenas van la API de Fragua (fragua.json) y su orden Escena (tools/escena.dash), de FRAGUA_DIR (por
defecto ~/Projects/fragua): el editor de escenas los busca en su cajón.
"""

import os
import shutil
import subprocess
import sys
from pathlib import Path

raiz = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(raiz / "tools"))
from iconos_wb import Lienzo, info, cajon, documento, NEGRO, BLANCO, AZUL, WBTOOL, WBDRAWER, WBPROJECT   # noqa: E402


def icono():
    """Un yunque con una chispa, sobre una ventana oscura."""
    l = Lienzo(40, 26)
    l.rect(0, 0, 39, 25, NEGRO)
    l.rect(1, 1, 38, 24, NEGRO)
    l.marco(0, 0, 39, 25, AZUL)
    l.rect(8, 9, 33, 12, BLANCO)            # la cara del yunque
    l.rect(4, 9, 8, 10, BLANCO)             # el pico
    l.rect(15, 13, 26, 16, BLANCO)          # la cintura
    l.rect(11, 17, 30, 20, BLANCO)          # el pie
    for x, y in ((20, 4), (22, 3), (24, 5), (18, 2), (26, 3)):   # chispas
        l.punto(x, y, AZUL)
        l.punto(x + 1, y, AZUL)
    return l


def situar(icono, x, y):
    """El icono en (x, y) de su cajón (do_CurrentX/Y)"""
    b = bytearray(icono)
    b[58:62] = x.to_bytes(4, "big")
    b[62:66] = y.to_bytes(4, "big")
    return bytes(b)


def poner(fichero, icono, x, y, dibujo, columna, dash, os4):
    """El icono en su sitio: (x, y), o en AmigaOS 4 el de color (tools/iconos_os4.py de Dash), en su casilla"""
    if os4:
        sys.path.insert(0, str(dash / "tools"))
        import iconos_os4
        svg = raiz / f"paquete/iconos/{dibujo}.svg"
        # (el cajón, con sitio para sus tres iconos)
        icono = iconos_os4.con_color(icono, svg if svg.exists() else dash / f"paquete/iconos/{dibujo}.svg",
                                     iconos_os4.ventana(3, 1) if fichero.parent.name == "paquete-os4" else None)
        icono = iconos_os4.situar(icono, columna, 0)
    else:
        icono = situar(icono, x, y)
    fichero.write_bytes(icono)


def main():
    os4 = "--aos4" in sys.argv                 # AmigaOS 4 (PowerPC): los programas, con ./dash --aos4
    args = [a for a in sys.argv[1:] if a != "--aos4"]
    version = args[0] if args else "0.0"
    dash = Path(args[1]) if len(args) > 1 else Path.home() / "Projects/FreeMEMLang"
    fragua = Path(args[2]) if len(args) > 2 else Path.home() / "Projects/fragua"
    compila = [str(dash / "dash"), *(["--aos4"] if os4 else [])]
    build = raiz / "build"
    build.mkdir(exist_ok=True)
    subprocess.run([*compila, str(raiz / "src/main.dash"), "-o", str(build / "Forja")], check=True)
    dest = build / ("paquete-os4" if os4 else "paquete")
    shutil.rmtree(dest, ignore_errors=True)
    caj = dest / "Forja"
    caj.mkdir(parents=True)
    poner(dest / "Forja.info", info(cajon(), WBDRAWER), 10, 6, "forja_cajon", 0, dash, os4)
    shutil.copy(build / "Forja", caj / "Forja")
    os.chmod(caj / "Forja", 0o755)
    poner(caj / "Forja.info", info(icono(), WBTOOL, pila=65536), 10, 6, "forja", 0, dash, os4)
    # el Amiga lee ISO-8859-1: los LEEME, de UTF-8 a Latin-1
    for nombre, md in (("LEEME", "README.md"), ("README", "README.en.md")):
        (caj / nombre).write_bytes((raiz / md).read_text().encode("latin-1", "replace"))
    poner(caj / "LEEME.info", info(documento(), WBPROJECT, herramienta="SYS:Utilities/MultiView"), 90, 6, "documento", 1, dash, os4)
    poner(caj / "README.info", info(documento(), WBPROJECT, herramienta="SYS:Utilities/MultiView"), 160, 6, "documento", 2, dash, os4)
    shutil.copy(raiz / "LICENSE", caj / "LICENSE")
    # la imagen del icono de los .forja (Forja la copia con icon_save y le pone su herramienta)
    sys.path.insert(0, str(raiz / "tools"))
    from plantillas import icono_proyecto
    (caj / "Iconos").mkdir()
    proyecto = icono_proyecto()
    if os4:
        import iconos_os4
        proyecto = iconos_os4.con_color(proyecto, raiz / "paquete/iconos/proyecto.svg")
    (caj / "Iconos" / "proyecto.info").write_bytes(proyecto)
    # las extensiones (extensiones/<X>/: su manifiesto y su programa) en Forja/Extensiones/<X>/; git es una de ellas,
    # y lib/forja.dash para escribir más. Contar es el ejemplo: va en el repositorio, no en el paquete
    for d in sorted((raiz / "extensiones").iterdir()):
        man = d / "manifiesto.txt"
        if not man.exists() or d.name == "Contar":
            continue
        prog, fuente = d.name, None
        for linea in man.read_text().splitlines():
            if linea.split("#")[0].strip().startswith("programa"):
                prog = linea.split("=", 1)[1].split("#")[0].strip()
        for f in d.glob("*.dash"):
            if "\nMain" in f.read_text() or f.read_text().startswith("Main"):
                fuente = f
        if fuente is None:
            continue
        ext = caj / "Extensiones" / d.name
        ext.mkdir(parents=True)
        subprocess.run([*compila, str(fuente), "-o", str(ext / prog)], check=True)
        os.chmod(ext / prog, 0o755)
        (ext / "manifiesto.txt").write_bytes(man.read_text().encode("latin-1", "replace"))
        if d.name == "Escenas":
            # lo que el editor de escenas necesita de Fragua, en su cajón: la API y la orden Escena
            if not (fragua / "api/fragua.json").exists():
                sys.exit("No encuentro Fragua en %s (su api/fragua.json): dalo como tercer argumento" % fragua)
            shutil.copy(fragua / "api/fragua.json", ext / "fragua.json")
            subprocess.run([*compila, "escena.dash", "-o", str(ext / "Escena")], cwd=fragua / "tools", check=True)
            os.chmod(ext / "Escena", 0o755)
    (caj / "lib").mkdir()
    shutil.copy(raiz / "lib/forja.dash", caj / "lib/forja.dash")
    # sync.dash (pistas de sincronía y medidor, para demos y juegos: la extensión Demos), también fuera de la plantilla
    shutil.copy(raiz / "plantillas/demo/sync.dash", caj / "lib/sync.dash")
    # el catálogo inglés (tools/catalogos.py), junto al programa: PROGDIR:Catalogs/english
    subprocess.run([sys.executable, str(raiz / "tools/catalogos.py"), str(dash), "catalog"], check=True)
    shutil.copytree(build / "Catalogs", caj / "Catalogs")
    # los de las extensiones, junto a su programa (su PROGDIR:Catalogs/english)
    for d in sorted((build / "Extensiones").glob("*/Catalogs")):
        if (caj / "Extensiones" / d.parent.name).exists():
            shutil.copytree(d, caj / "Extensiones" / d.parent.name / "Catalogs")
    lha = build / f"forja-{version}{'-os4' if os4 else ''}.lha"
    lha.unlink(missing_ok=True)
    subprocess.run(["/opt/amiga/bin/lha", "ao5q", str(lha), "Forja", "Forja.info"], cwd=dest, check=True)
    print(lha, lha.stat().st_size, "bytes")


if __name__ == "__main__":
    main()
