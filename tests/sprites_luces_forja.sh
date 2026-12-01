#!/bin/sh
# Los pinceles de luces del editor de sprites (paleta LED, neón y LEDs) con un usuario de prueba
# (tests/sprites_luces_forja.dash), en FS-UAE.
# Acaba con "TODO BIEN" si todo fue bien.
#
#   tests/sprites_luces_forja.sh DASH_DIR [captura.png segundos...]
#
# Necesita DASH_KICKSTART (3.1). RTG=1: AmigaOS 3.2 con 256 colores (donde se ven los colores). CAPTURAS=cajón:
# la captura que hace la prueba.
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
# el editor es una extensión de Forja
. "$aqui/tests/extension.sh"
extension Sprites editor_sprites
python3 -I -c "import sys; open(sys.argv[1], 'w').write('32 32 4\n' + '\n'.join(['0' * 32] * 32) + '\npaleta 000000 FFFFFF 777777 BBBBBB 444444 AA0000 FF5555 AA5500 FFAA00 FFFF55 00AA00 55FF55 00AAAA 55FFFF 0000AA 5555FF\n')" "$tmp/vacio.txt"
python3 -I "$aqui/tests/iff.py" escribir "$tmp/sys/Prueba/juego/vacio.iff" "$tmp/vacio.txt" --frja "1 0 32 6"
"$dash/dash" "$aqui/tests/sprites_luces_forja.dash" -o "$tmp/sys/Prueba/SpritesLuces"
{
  echo "SetEnv FORJA_SONDA 1"
  echo "SetEnv FORJA_PRUEBA DH0:Prueba/juego/vacio.iff"
  echo "Run >NIL: DH0:Prueba/SpritesLuces"
} >> "$tmp/sys/S/Startup-Extra"
shots=""
for s in "$@"; do shots="$shots --screenshot $s ${png%.png}-$s.png"; done
cd "$dash" && python3 tools/emu_run.py --timeout ${TIEMPO:-240} $maquina --system "$tmp/sys" ${REAL:+--set uae_cpu_speed=real} --keep "$tmp/disco" $shots "$tmp/Forja" || true
iconv -f latin1 -t utf-8 "$tmp/disco/Prueba/sprites_luces.txt" 2>/dev/null || echo "FALLO: no hay registro"
if [ -n "$CAPTURAS" ]; then mkdir -p "$CAPTURAS"; for f in "$tmp"/disco/Prueba/capturas/*.png; do [ -f "$f" ] && cp "$f" "$CAPTURAS/${PREFIJO:-}$(basename "$f")"; done; fi
