#!/bin/sh
# Las capturas del curso del juego de motos de Fragua (docs/tutorial/moto.md de Fragua) y la prueba de lo que el curso
# cuenta que se hace en Forja: un usuario de prueba (tests/curso_moto.dash) recorre Voltio (examples/moto de Fragua)
# con Sprites, Mapas y Escenas, hace el tileset en Mapas (el de LEDs y los dibujos de Sprites cortados en tiles),
# escribe un evento en el inspector, hace el proyecto y juega con F5. Después mira que el tileset hecho en Forja es
# el de Voltio (tests/iff.py). Acaba con "TODO BIEN" dos veces si todo fue bien.
#
#   tests/curso_moto.sh DASH_DIR FRAGUA_DIR [CAPTURAS]
#
# DASH_DIR: un Dash con dashc para el Amiga hecho (make -C dashc amiga). FRAGUA_DIR: Fragua (api/fragua.json, la orden
# Escena, src/ y examples/moto). CAPTURAS: el cajón donde dejar las capturas (curso_*.png, 1024 x 768). En AmigaOS 3.2
# con tarjeta gráfica (sys32rtg8), como las demás pruebas de Escenas.
set -e
dash=$(cd "$1" && pwd); fragua=$(cd "$2" && pwd)
capturas=${3:-}
aqui=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
"$dash/dash" "$aqui/src/main.dash" -o "$tmp/Forja"
cp -r "${SISTEMA:-$HOME/.cache/dash-emu/sys32rtg8}" "$tmp/sys"
chmod -R u+w "$tmp/sys"
export DASH_EMU_SYS_32_RTG="$tmp/sys"
export DASH_KICKSTART_32="${DASH_KICKSTART_32:-$HOME/Descargas/Telegram Desktop/Kickstart v3.2.3 A1200.47.115_Pack_noSCSI.rom}"
mkdir -p "$tmp/sys/Prueba/capturas" "$tmp/sys/Prueba/curso"
. "$aqui/tests/extension.sh"
extension Sprites editor_sprites
extension Mapas editor_mapas
extension Escenas editor_escenas
cp "$fragua/api/fragua.json" "$tmp/sys/Prueba/Extensiones/Escenas/fragua.json"
(cd "$fragua/tools" && "$dash/dash" escena.dash -o "$tmp/sys/Prueba/Extensiones/Escenas/Escena") >/dev/null
# Fragua y Voltio, sin su proyecto (el curso lo hace)
mkdir -p "$tmp/sys/Prueba/fragua/examples"
cp -r "$fragua/src" "$fragua/fragua.dash" "$tmp/sys/Prueba/fragua/"
cp -r "$fragua/examples/moto" "$tmp/sys/Prueba/fragua/examples/"
rm -f "$tmp/sys/Prueba/fragua/examples/moto/"*.forja "$tmp/sys/Prueba/fragua/examples/moto/"*.info
# un mapa vacío para hacer el tileset (40 x 14, tiles de 16, sin tileset)
python3 -I "$aqui/tests/fmap.py" escribir "$tmp/sys/Prueba/curso/nuevo.fmap" 40 14 16 "" "carretera:" >/dev/null
mkdir -p "$tmp/sys/Dash"
cp "$dash/dashc/build/dashc.amiga" "$tmp/sys/Dash/dashc"
cp "$dash"/dashc/build/dashc_*.drt "$tmp/sys/Dash/"
"$dash/dash" "$aqui/tests/curso_moto.dash" -o "$tmp/sys/Prueba/CursoMoto"
{
  echo "C:MakeDir >NIL: ENV:Forja"
  echo "SetEnv Forja/dashc DH0:Dash/dashc"
  echo "SetEnv Forja/escenas_preguntar 0"
  echo "SetEnv FORJA_SONDA 1"
  echo "SetEnv FORJA_PRUEBA DH0:Prueba/fragua/examples/moto/voltio.dash"
  echo "Run >NIL: DH0:Prueba/CursoMoto"
} >> "$tmp/sys/S/Startup-Extra"
cd "$dash" && python3 tools/emu_run.py --timeout ${TIEMPO:-900} --machine rtg --system "$tmp/sys" --keep "$tmp/disco" "$tmp/Forja" || true
iconv -f latin1 -t utf-8 "$tmp/disco/Prueba/curso_moto.txt" 2>/dev/null || echo "FALLO: no hay registro"
if [ -n "$capturas" ]; then mkdir -p "$capturas"; cp "$tmp"/disco/Prueba/capturas/*.png "$capturas/" 2>/dev/null || true; fi
[ -n "$GUARDAR" ] && mkdir -p "$GUARDAR" && cp -r "$tmp/disco/Prueba/curso" "$tmp/disco/Prueba/fragua/examples/moto" "$GUARDAR/"
# el tileset hecho en Forja (el de LEDs y los seis dibujos cortados en tiles) es el de Voltio
python3 -I - "$aqui/tests/iff.py" "$tmp/disco/Prueba/curso/tiles.iff" "$fragua/examples/moto/tiles.iff" <<'PY'
import runpy, sys
iff = runpy.run_path(sys.argv[1])
def pixeles(ruta):
    try:
        r = iff["leer"](ruta)
        return (r["ancho"], r["alto"], r["paleta"][:16], r["filas"])
    except Exception as x:
        return "error: %s" % x
a, b = pixeles(sys.argv[2]), pixeles(sys.argv[3])
if a == b:
    print("bien: el tileset hecho en Forja es el de Voltio")
    print("TODO BIEN")
else:
    print("FALLO: el tileset hecho en Forja no es el de Voltio: %r / %r" % (str(a)[:300], str(b)[:300]))
PY
