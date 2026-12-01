#!/bin/sh
# El editor de escenas con un juego de motos (tests/moto_escena.py) y un usuario de prueba (tests/escenas_moto.dash),
# en FS-UAE: los ajustes del juego (pantalla de scroll y paleta LED), F5 con el nivel largo y Motorbike en "¿Qué
# quieres que haga?". Después mira juego.fragua, juego.dash y main.dash. Acaba con "TODO BIEN" dos veces si todo fue bien.
#
#   tests/escenas_moto.sh DASH_DIR FRAGUA_DIR [captura.png segundos...]
#
# DASH_DIR: un Dash con dashc para el Amiga hecho (make -C dashc amiga). FRAGUA_DIR: Fragua (api/fragua.json, la orden
# Escena y src/). En AmigaOS 3.2 con tarjeta gráfica (sys32rtg8: compila deprisa); A1200=1, en el A1200 con 3.1 (compilar
# el juego allí tarda más de 10 minutos). CAPTURAS=cajón: las capturas que hace la prueba.
set -e
dash=$(cd "$1" && pwd); fragua=$(cd "$2" && pwd); shift 2
png=""
if [ $# -gt 0 ]; then png=$1; shift; fi
aqui=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
"$dash/dash" "$aqui/src/main.dash" -o "$tmp/Forja"
maquina=""
if [ -z "$A1200" ]; then
  cp -r "${SISTEMA:-$HOME/.cache/dash-emu/sys32rtg8}" "$tmp/sys"
  export DASH_EMU_SYS_32_RTG="$tmp/sys"
  export DASH_KICKSTART_32="${DASH_KICKSTART_32:-$HOME/Descargas/Telegram Desktop/Kickstart v3.2.3 A1200.47.115_Pack_noSCSI.rom}"
  maquina="--machine rtg"
else
  cp -r "$HOME/.cache/dash-emu/sys31muisslweb" "$tmp/sys"
fi
mkdir -p "$tmp/sys/Prueba/capturas"
. "$aqui/tests/extension.sh"
extension Escenas editor_escenas
cp "$fragua/api/fragua.json" "$tmp/sys/Prueba/Extensiones/Escenas/fragua.json"
(cd "$fragua/tools" && "$dash/dash" escena.dash -o "$tmp/sys/Prueba/Extensiones/Escenas/Escena") >/dev/null
# Fragua (main.dash importa ../fragua.dash) y el juego
mkdir -p "$tmp/sys/Prueba/fragua"
cp -r "$fragua/src" "$fragua/fragua.dash" "$tmp/sys/Prueba/fragua/"
python3 -I "$aqui/tests/moto_escena.py" "$tmp/sys/Prueba/fragua/moto"
mkdir -p "$tmp/sys/Dash"
cp "$dash/dashc/build/dashc.amiga" "$tmp/sys/Dash/dashc"
cp "$dash"/dashc/build/dashc_*.drt "$tmp/sys/Dash/"
"$dash/dash" "$aqui/tests/escenas_moto.dash" -o "$tmp/sys/Prueba/EscenasMoto"
{
  echo "C:MakeDir >NIL: ENV:Forja"
  echo "SetEnv Forja/dashc DH0:Dash/dashc"
  echo "SetEnv FORJA_SONDA 1"
  echo "SetEnv FORJA_PRUEBA DH0:Prueba/fragua/moto/nivel.escena"
  echo "Run >NIL: DH0:Prueba/EscenasMoto"
} >> "$tmp/sys/S/Startup-Extra"
shots=""
for s in "$@"; do shots="$shots --screenshot $s ${png%.png}-$s.png"; done
cd "$dash" && python3 tools/emu_run.py --timeout ${TIEMPO:-600} $maquina --system "$tmp/sys" --keep "$tmp/disco" $shots "$tmp/Forja" || true
iconv -f latin1 -t utf-8 "$tmp/disco/Prueba/escenas_moto.txt" 2>/dev/null || echo "FALLO: no hay registro"
if [ -n "$CAPTURAS" ]; then mkdir -p "$CAPTURAS"; cp "$tmp"/disco/Prueba/capturas/*.png "$CAPTURAS/" 2>/dev/null || true; fi
[ -n "$GUARDAR" ] && cp -r "$tmp/disco/Prueba/fragua/moto" "$GUARDAR"
python3 -I - "$tmp/disco/Prueba/fragua/moto" <<'PY'
import json, os, sys
d = sys.argv[1]
try:
    j = json.load(open(os.path.join(d, "juego.fragua"), encoding="utf-8"))
    juego = open(os.path.join(d, "juego.dash"), encoding="utf-8").read()
    main = open(os.path.join(d, "main.dash"), encoding="utf-8").read()
except Exception as x:
    print("FALLO: los ficheros del juego: %s" % x)
    sys.exit(0)
ok = j.get("screen") == "scroll" and j.get("palette") == "led" and j.get("palette_file") == "leds.iff" \
    and j.get("title") == "Moto" and "open_scroll_screen(320, 256, 4)" in juego and "led_palette([0x40FF40" in juego \
    and 's = game_screen("Moto")' in main and 'import "juego.dash"' in main \
    and '# (en game_screen, de juego.dash) s.palette("leds.iff", 0)' in main \
    and os.path.exists(os.path.join(d, "nivel.dash"))
print("bien: juego.fragua, juego.dash y main.dash" if ok else "FALLO: juego.fragua, juego.dash y main.dash: %r\n%s\n%s" % (j, juego, main))
if ok:
    print("TODO BIEN")
PY
