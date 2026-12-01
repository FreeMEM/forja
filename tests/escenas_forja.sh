#!/bin/sh
# El editor de escenas (la extensión Escenas) con un usuario de prueba (tests/escenas_forja.dash), en FS-UAE: abre
# level1.escena de la plantilla de plataformas de Fragua, añade y renombra un nodo con teclas, lo cambia en el
# inspector, lo mueve con las flechas y arrastrándolo, deshace, duplica y quita, guarda y juega (F5). Después mira el
# .escena guardado. Acaba con "TODO BIEN" dos veces si todo fue bien.
#
#   tests/escenas_forja.sh DASH_DIR FRAGUA_DIR [captura.png segundos...]
#
# DASH_DIR: un Dash con dashc para el Amiga hecho (make -C dashc amiga). FRAGUA_DIR: Fragua (su api/fragua.json, su
# orden Escena, tools/escena.dash, y la plantilla de plataformas). Necesita DASH_KICKSTART (3.1).
#   RTG=1 ...                                        # AmigaOS 3.2 con tarjeta gráfica: la disposición grande
#   SISTEMA=~/.cache/dash-emu/sys32rtg38 RTG=1 ...   # con MUI 3.8
#   SIN_JUGAR=1 ...                                  # sin F5 (más corta)
#   CAPTURAS=cajón ...                               # las capturas que hace la prueba (árbol, añadir, inspector...)
set -e
dash=$(cd "$1" && pwd); fragua=$(cd "$2" && pwd); shift 2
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
mkdir -p "$tmp/sys/Prueba"
# el editor es una extensión de Forja; junto a él, la API de Fragua y su orden Escena
. "$aqui/tests/extension.sh"
extension Escenas editor_escenas
cp "$fragua/api/fragua.json" "$tmp/sys/Prueba/Extensiones/Escenas/fragua.json"
(cd "$fragua/tools" && "$dash/dash" escena.dash -o "$tmp/sys/Prueba/Extensiones/Escenas/Escena") >/dev/null
# Fragua y su plantilla, como en su repositorio (main.dash importa ../../fragua.dash)
mkdir -p "$tmp/sys/Prueba/fragua/plantilla"
cp -r "$fragua/src" "$fragua/fragua.dash" "$tmp/sys/Prueba/fragua/"
cp -r "$fragua/plantilla/plataformas" "$tmp/sys/Prueba/fragua/plantilla/"
# dashc en DH0:Dash, con sus runtimes al lado
mkdir -p "$tmp/sys/Dash"
cp "$dash/dashc/build/dashc.amiga" "$tmp/sys/Dash/dashc"
cp "$dash"/dashc/build/dashc_*.drt "$tmp/sys/Dash/"
"$dash/dash" "$aqui/tests/escenas_forja.dash" -o "$tmp/sys/Prueba/EscenasForja"
{
  echo "C:MakeDir >NIL: ENV:Forja"
  echo "SetEnv Forja/dashc DH0:Dash/dashc"
  echo "SetEnv FORJA_SONDA 1"
  [ -n "$SIN_JUGAR" ] && echo "SetEnv ESCENAS_SIN_JUGAR 1"
  echo "SetEnv FORJA_PRUEBA DH0:Prueba/fragua/plantilla/plataformas/level1.escena"
  echo "Run >NIL: DH0:Prueba/EscenasForja"
} >> "$tmp/sys/S/Startup-Extra"
shots=""
for s in "$@"; do shots="$shots --screenshot $s ${png%.png}-$s.png"; done
cd "$dash" && python3 tools/emu_run.py --timeout ${TIEMPO:-500} $maquina --system "$tmp/sys" --keep "$tmp/disco" $shots "$tmp/Forja" || true
iconv -f latin1 -t utf-8 "$tmp/disco/Prueba/escenas_forja.txt" 2>/dev/null || echo "FALLO: no hay registro"
if [ -n "$CAPTURAS" ]; then mkdir -p "$CAPTURAS"; cp "$tmp"/disco/Prueba/capturas/*.png "$CAPTURAS/" 2>/dev/null || true; fi
[ -n "$GUARDAR" ] && cp -r "$tmp/disco/Prueba/fragua/plantilla/plataformas" "$GUARDAR"
# la escena guardada: el Label nuevo, llamado Tiempo, en x 128 + lo arrastrado (en la rejilla de 16), y nada perdido
python3 -I - "$tmp/disco/Prueba/fragua/plantilla/plataformas/level1.escena" <<'PY'
import json, sys
try:
    e = json.load(open(sys.argv[1], encoding="utf-8"))
except Exception as x:
    print("FALLO: la escena guardada no se lee: %s" % x)
    sys.exit(0)
r = e["root"]
hijos = {h["name"]: h for h in r.get("children", [])}
t = hijos.get("Tiempo")
ok = e.get("fragua") == 1 and e.get("name") == "Level1" and t is not None and t["type"] == "Label" \
    and t["props"].get("x", 0) % 16 == 0 and t["props"].get("x", 0) > 128 and "Tiempo2" not in hijos \
    and hijos["Map"]["props"]["spawn"]["coin"] == "coin.escena" and hijos["Score"]["props"]["prefix"] == "SCORE " \
    and "editor" in e
print("bien: la escena guardada" if ok else "FALLO: la escena guardada: %r" % (t, ))
if ok:
    print("TODO BIEN")
PY
