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
- Lo que salió al probarlo en el emulador:
  - Pintar tardaba 2,6 s en 640 x 256: los tramados eran un rectángulo por punto. Ahora son rayas de puntos (con
    `gfx_pattern`) y el mapa se trama por tramos de celdas llenas: 0,2 s.
  - `mui_canvas_mouse_x/_y` vienen desde la esquina de la zona; la función de dibujo, en la ventana: se suma la
    esquina.
  - Dash tiene 8 mapas (`tilemap_*`, del 0 al 7): la vista los pedía desde el 8 y no leía ninguno.
  - Una orden lanzada con `run_capture` no tiene el `PROGDIR:` del editor ("Please insert volume PROGDIR"): se le
    pasa la ruta real (`file_real_path`).
  - La extensión va con prioridad -1: una captura de pantalla de otro programa la pilla a medio pintar. La prueba
    espera a que el contador de dibujos (`ENV:FORJA_ESCENAS_DIBUJOS`) se quede quieto.
  - La ráfaga de flechas (un paso de deshacer) cuenta la pausa desde que se acabó de atender la tecla: pintar no es
    una pausa del usuario.
- Fase 3 empezada: recursos del cajón (Imágenes, Mapas, Sonidos, Escenas) con Poner y Editar; escenas de dentro y
  objetos del mapa pintados con su imagen; doble clic en la vista abre el fichero en su editor.
- Fase 4 empezada: página Comp. con los comportamientos del nodo (sus propiedades se cambian como las del nodo),
  añadir, quitar y ordenar; "¿Qué quieres que haga?" al añadir un Body2D (se apaga con `ENV:Forja/escenas_preguntar`
  = 0).
- Catálogo inglés traducido (`extensiones/Escenas/catalogos/english.ct`); los textos van del 1001 en adelante (los de
  80 a 145 son de Sprites, que se importa, y los de 400 a 442, de `lib/red`).

### 2026-12-01: estado de las pruebas
- `tests/escenas_forja.sh` pasa entera (con F5: guarda, convierte con `Escena`, Forja compila y el juego se ve; Parar
  de Forja lo acaba y el editor vuelve delante con "Jugaste") en RTG con MUI 5 (`sys32rtg8`) y con MUI 3.8
  (`sys32rtg38`). En 640 x 256 con 4 colores (`sys31muisslweb`, A1200) pasa todo lo del editor; F5 también llega a
  jugar, pero compilar la plantilla de Fragua con `dashc` en un A1200 emulado sin JIT tarda más de 10 minutos.
- Un juego de Fragua no tiene ventana: el teclado se queda en la del editor. Mientras se juega, el editor no atiende
  teclas (las flechas del juego movían nodos).
- `input_key` no llega a `key_down` (que lee la matriz del teclado): una prueba no puede pulsar Esc a un juego de
  Fragua; lo para con el botón Parar de Forja.

### 2026-12-01: lo justo para la moto (rama `mapas-moto`, lo pidió el usuario)
- "¿Qué quieres que haga?" ofrece Motorbike, la segunda (tras Platformer).
- **Juego > Ajustes del juego...** (`ajustes.dash`): pantalla normal o de scroll de hardware, y paleta de un fichero o
  LED. Se guardan en `juego.fragua` (JSON, en el cajón de la escena) y el editor escribe `juego.dash`, con
  `game_screen(title)`: abre la pantalla (`open_screen` u `open_scroll_screen(320, 256, 4)`), pone la paleta
  (`s.palette(...)` o `led_palette([...])` con los colores de la paleta LED de Sprites y Mapas) y la vista (con scroll,
  `set_view(0, 0, 320, 232)`: el marcador debajo). Si `main.dash` aún abre la pantalla él mismo, el editor lo cambia en
  Forja (`CAMBIAR`, se ve y Amiga-Z lo deshace): la línea de `open_screen` pasa a `game_screen("título")`, sus líneas de
  paleta y `set_view` quedan comentadas (lo que decían va a los ajustes) y se importa `juego.dash`. F6 también abre la
  pantalla con `game_screen` si hay `juego.dash`.
- F5 con un nivel de 600 columnas de scroll, en RTG (`tests/escenas_moto.sh`): 5 s hasta jugar; la moto de neón va
  sola por la carretera de LEDs, salta la joroba y la cámara la sigue píxel a píxel.
- `screen_save_png` de una pantalla de scroll no saca lo que se ve (parece que el principio de su bitmap): las capturas del
  juego, del emulador (`--screenshot`).
- `tools/paquete.py` pone junto a la extensión `fragua.json` y la orden `Escena`, de Fragua (`FRAGUA_DIR`, tercer
  argumento; por defecto `~/Projects/fragua`).

### 2026-12-01: lo que pidió el curso de la moto (rama `curso-moto`, lo pidió el usuario)
El curso de Voltio (`docs/tutorial/moto.md` de Fragua) se hizo en Forja de verdad, y salieron tres huecos:
- **Eventos en el inspector.** La página Event. solo los enseñaba. Ahora Return en un evento lo escribe en JSON (la
  señal y sus acciones), una fila vacía lo quita y **+ Evento** abre uno nuevo con una plantilla. Comprueba que cada
  acción existe en la API (si no, dice cuáles hay). Con deshacer. La hoja de eventos con listas sigue en la fase 5.
- **Mapas: "Añadir una imagen..."** (página Mapa): un dibujo de Sprites más grande que un tile (coche, autobús,
  rótulo) se corta en tiles al final del tileset, que se guarda, y queda copiado para pegarlo con Amiga-V. Con el
  tileset de LEDs y los seis dibujos de Voltio da su `tiles.iff` igual, píxel a píxel. "Choques a la vez" ya no toca
  el choque de los tiles que van detrás de los de LEDs (un coche pintado ponía sólido, plataforma y escalera).
- **Mapas: las clases de objeto se guardan en inglés** (`player`, `door`...), como las usan Fragua y sus ejemplos;
  se enseñan en el idioma del usuario. Con Forja en castellano se guardaba "jugador" y la escena de Fragua no la
  encontraba.
- `tests/curso_moto.sh <Dash> <Fragua> [cajón]`: el usuario de prueba del curso. Recorre Voltio con las tres
  extensiones, hace el proyecto, el tileset y un evento, juega con F5 y deja las capturas del curso. Pasa entera en
  RTG (`sys32rtg8`).

## Lo que falta (de las fases 0 a 4)

- Fase 0: las otras cinco plantillas de juego (cenital, matamarcianos, puzle, carreras, isométrico) como proyectos.
- Fase 1: ninguna prueba en MUI 3.8 (`sys32rtg38`) todavía; el árbol no se reordena arrastrando (sí con Alt +
  flechas); varios nodos elegidos a la vez.
- Fase 2: elegir con caja; desplazar copiando lo pintado (`ScrollRaster`); la mitad de zoom en Cajas; Cajas solo con
  muchos nodos; las medidas de tiempos con tope.
- Fase 3: arrastrar de Recursos a la vista (hoy: elegir y Return o Poner); cambios locales de una instancia ("*" y
  ">" del diseño); miniaturas; "Dónde se usa"; Traer...; ver la escena de dentro con sus cajas en Cajas.
- Fase 4: "Solo los que valen para este nodo" en la lista de comportamientos y los avisos de dos que mueven (la API
  no dice para qué nodos vale cada uno ni qué toca); el recorrido 4.1 grabado.
- Ajustes del juego: hechos la pantalla y la paleta; faltan las acciones de entrada, las variables, la escena inicial,
  el tamaño de la pantalla y la máquina objetivo.
