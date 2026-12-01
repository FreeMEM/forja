#!/bin/sh
# El editor de mapas con un nivel largo de motos (tests/nivel_moto.py: 600 x 14, tileset de LEDs) y un usuario de
# prueba (tests/mapas_largo_forja.dash), en FS-UAE: el minimapa, ir al principio y al final, elegir un tramo,
# copiarlo, repetirlo, deshacer y rehacer, pintar una rampa (con su choque a la vez) y guardar. Después mira el mapa guardado con
# tests/fmap.py. Acaba con "TODO BIEN" dos veces si todo fue bien.
#
#   tests/mapas_largo_forja.sh DASH_DIR [captura.png segundos...]
#   CAPTURAS=cajón [PREFIJO=rtg_] ...   # las capturas que hace la prueba (el nivel, el tramo repetido)
#
# Necesita DASH_KICKSTART (3.1). RTG=1: AmigaOS 3.2 con 256 colores (donde se ven los colores de los LEDs).
set -e
dash=$1; shift
png=""
if [ $# -gt 0 ]; then png=$1; shift; fi
aqui=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
"$dash/dash" "$aqui/src/main.dash" -o "$tmp/Forja"
maquina=""
if [ -n "$RTG" ]; then
  cp -r "${SISTEMA:-$HOME/.cache/dash-emu/sys32rtg8}" "$tmp/sys"
  export DASH_EMU_SYS_32_RTG="$tmp/sys"
  export DASH_KICKSTART_32="${DASH_KICKSTART_32:-$HOME/Descargas/Telegram Desktop/Kickstart v3.2.3 A1200.47.115_Pack_noSCSI.rom}"
  maquina="--machine rtg"
else
  cp -r "$HOME/.cache/dash-emu/sys31muisslweb" "$tmp/sys"
fi
mkdir -p "$tmp/sys/Prueba/capturas"
cp -r "$aqui/tests/prueba/." "$tmp/sys/Prueba/"
. "$aqui/tests/extension.sh"
extension Mapas editor_mapas
python3 -I "$aqui/tests/nivel_moto.py" "$tmp/sys/Prueba/juego/leds.iff" "$tmp/sys/Prueba/juego/nivel.fmap" 600
"$dash/dash" "$aqui/tests/mapas_largo_forja.dash" -o "$tmp/sys/Prueba/MapasLargo"
{
  echo "SetEnv FORJA_SONDA 1"
  echo "SetEnv FORJA_PRUEBA DH0:Prueba/juego/nivel.fmap"
  echo "Run >NIL: DH0:Prueba/MapasLargo"
} >> "$tmp/sys/S/Startup-Extra"
shots=""
for s in "$@"; do shots="$shots --screenshot $s ${png%.png}-$s.png"; done
cd "$dash" && python3 tools/emu_run.py --timeout ${TIEMPO:-300} $maquina --system "$tmp/sys" --keep "$tmp/disco" $shots "$tmp/Forja" || true
iconv -f latin1 -t utf-8 "$tmp/disco/Prueba/mapas_largo.txt" 2>/dev/null || echo "FALLO: no hay registro"
if [ -n "$CAPTURAS" ]; then mkdir -p "$CAPTURAS"; for f in "$tmp"/disco/Prueba/capturas/*.png; do [ -f "$f" ] && cp "$f" "$CAPTURAS/${PREFIJO:-}$(basename "$f")"; done; fi
# el mapa guardado: el tramo de 0 a 11 (filas 10 a 12) repetido dos veces (columnas 12 a 35), la rampa pintada en 4, 9
# con su choque
python3 -I - "$aqui/tests/fmap.py" "$tmp/disco/Prueba/juego/nivel.fmap" <<'PY'
import runpy, sys
f = runpy.run_path(sys.argv[1])
ancho, alto, tile, tileset, capas, objetos = f["leer"](sys.argv[2], True)
t, ch = capas[0][3], capas[1][3]
rep = all(t[y * ancho + x] == t[y * ancho + x % 12] and ch[y * ancho + x] == ch[y * ancho + x % 12] for y in range(10, 13) for x in range(12, 36))
ok = (ancho, alto, tileset) == (600, 14, "leds.iff") and rep and t[9 * ancho + 4] == 5 and ch[9 * ancho + 4] == 5 \
    and sum(1 for o in objetos if o[2] == "rival") == 3
print("bien: el mapa guardado" if ok else "FALLO: el mapa guardado: %r" % ((ancho, alto, tileset, rep, t[9 * ancho + 4], ch[9 * ancho + 4], [o[:3] for o in objetos[:6]]),))
if ok:
    print("TODO BIEN")
PY
