# Escenas: plan y bitácora

Rama `escenas` (worktree `.worktrees/escenas`). La extensión Escenas, el editor de escenas de Fragua, según
`docs/ESCENAS_UX.md`. Encargo: fases 0, 1 y 2 de su sección 8; si sobra, la 3 y la 4. Para qué: hacer con Forja y
Fragua un juego original de motos de lado (estética de LEDs: fondo negro, pocos colores vivos, píxel grueso) y luego
un curso en castellano e inglés (recorrido 4.6).

Decisiones del usuario sobre la sección 10 del diseño:
- Nombres en el inspector: los de la API y el corto en castellano al lado ("x  posición x").
- El conversor `.escena` → `.dash` es una orden aparte de Fragua (`Escena`, `tools/escena.dash`), que sirve sin
  Forja; `tools/escena.py` es el del PC. El editor la llama al jugar.
- En lo demás, lo propuesto en la sección 10: F5 guarda sin preguntar, el `.dash` generado va con el proyecto, hoja de
  eventos por nodo, sin "Esperar" ni variables de nodo en la primera versión.

## Cómo está hecho

- `extensiones/Escenas/`: `editor_escenas.dash` (la ventana, los paneles, los eventos, Forja), `modelo.dash` (la
  escena: leer, escribir JSON estable, deshacer), `vista.dash` (la vista y las imágenes), `inspector.dash` (las
  filas y sus valores), `ui.dash` (botones, campos, textos). Todo se pinta en un lienzo, como Sprites y Mapas.
- Lo que sabe de los nodos sale de `api/fragua.json` de Fragua (junto al editor como `fragua.json`, o en
  `fragua/api/` del proyecto). Para el inspector, Fragua da ahora el nombre corto de cada nodo, propiedad y
  comportamiento (`name_es`, `name_en`) y `"control": "bits"` en las capas.
- F5: guarda, convierte con `Escena` las escenas del cajón cuyo `.dash` es más viejo, y pide a Forja `EJECUTAR` del
  programa del cajón; mira `ESTADO` cada medio segundo y, al acabar el juego, pone delante su ventana ("Jugaste N s").
- La sonda (`ENV:FORJA_SONDA`): `RAM:forja-escena.txt` (estado, elegido, mensaje y una línea por nodo con su sitio
  en la vista y en el árbol), `ENV:FORJA_ESCENAS_BOTONES` y `ENV:FORJA_ESCENAS_FILAS`.

## Pruebas

- `tests/escenas_forja.sh DASH_DIR FRAGUA_DIR [captura.png segundos...]`: el usuario de prueba
  (`tests/escenas_forja.dash`) con `level1.escena` de la plantilla de Fragua. `RTG=1` para la disposición grande;
  `SIN_JUGAR=1` sin F5.
- En Fragua: `tests/escena_amiga.sh DASH_DIR` (la orden `Escena` da lo mismo que `tools/escena.py`).

## Bitácora

### 2026-11-30
- Fase 0 (Fragua, rama `escenas`): la orden `Escena` en Dash, igual byte a byte que `tools/escena.py` en las ocho
  escenas de los ejemplos y la plantilla (en el emulador); nombres cortos y control de bits en la API; la parte
  `editor` del formato documentada. La posición sigue en `x` e `y` (no en una lista, como proponía el diseño): el 3D
  añadirá `z` sin cambiar el formato. La plantilla acaba con Esc (nadie atendía la acción `quit`).
- Fases 1 y 2 (Forja, rama `escenas`): la extensión entera, primera versión.
