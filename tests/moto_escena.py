#!/usr/bin/env python3
"""Un proyecto de motos de lado para la prueba de Escenas (tests/escenas_moto.sh): en CAJÓN, el nivel largo de
tests/nivel_moto.py (leds.iff y nivel.fmap, 600 x 14), una moto de neón (moto.iff: 8 fotogramas de 48 x 48, uno cada
10 grados, dibujados con el pincel de neón: centro, color y halo), la escena (nivel.escena: el mapa, la moto con
Motorbike, que va sola, y la cámara que la sigue) y main.dash como el de la plantilla de Fragua (open_screen y la
paleta de un fichero: los ajustes del juego lo cambian).

    python3 tests/moto_escena.py CAJÓN [ANCHO]
"""
import json
import math
import os
import runpy
import sys

aqui = os.path.dirname(os.path.abspath(__file__))
nivel = runpy.run_path(os.path.join(aqui, "nivel_moto.py"))
iff = runpy.run_path(os.path.join(aqui, "iff.py"))

W = 48
EJE = (14, 31)       # el eje de atrás; la rueda toca el suelo 5 más abajo
CIAN = 1


def tono(px, x, y, t, c):
    """El tono t (1 halo, 2 color, 3 centro) del color LED c, sin apagar uno más encendido (como el pincel de Sprites)"""
    if 0 <= x < W and 0 <= y < W:
        v = px[y][x]
        ahora = 0 if v == 0 else (v - 1) % 3 + 1
        if t == 3 or ahora < t:
            px[y][x] = 3 * c + t


def neon(px, x, y, c):
    for dy in range(-2, 3):
        for dx in range(-2, 3):
            d = abs(dx) + abs(dy)
            if d <= 2:
                tono(px, x + dx, y + dy, 3 - d, c)


def linea(px, a, b, c):
    (x0, y0), (x1, y1) = a, b
    n = int(max(abs(x1 - x0), abs(y1 - y0), 1))
    for i in range(n + 1):
        neon(px, round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n), c)


def fotograma(grados):
    px = [[0] * W for _ in range(W)]
    cx, cy = EJE[0], EJE[1] + 5
    s, co = math.sin(math.radians(grados)), math.cos(math.radians(grados))

    def g(p):
        dx, dy = p[0] - cx, p[1] - cy
        return (cx + co * dx + s * dy, cy + co * dy - s * dx)
    trazos = [[(14, 31), (24, 22), (36, 22), (38, 31)], [(36, 22), (34, 14), (39, 13)], [(19, 20), (28, 20)],
              [(26, 12), (22, 20)], [(25, 15), (34, 15)]]
    for t in trazos:
        for a, b in zip(t, t[1:]):
            linea(px, g(a), g(b), CIAN)
    for (ex, ey), r in (((14, 31), 5), ((38, 31), 5), ((26, 8), 3)):
        pts = [g((ex + r * math.cos(k * math.pi / 8), ey + r * math.sin(k * math.pi / 8))) for k in range(17)]
        for a, b in zip(pts, pts[1:]):
            linea(px, a, b, CIAN)
    return px


def moto(ruta):
    fotos = [fotograma(a) for a in range(-20, 60, 10)]
    filas = [[p for f in fotos for p in f[y]] for y in range(W)]
    iff["escribir"](ruta, W * len(fotos), W, 4, filas, nivel["paleta_led"]() + [0] * 240, frja="1 0 %d 6" % W)


ESCENA = {
    "fragua": 1,
    "name": "Nivel",
    "root": {
        "type": "Node", "name": "Nivel",
        "children": [
            {"type": "TileMap", "name": "Carretera", "props": {"file": "nivel.fmap"}},
            {"type": "Node2D", "name": "Moto", "props": {"x": 40, "y": 192},
             "behaviors": [{"type": "Motorbike", "props": {"player": False, "ai_speed": 3, "wheelbase": 24, "max_pitch": 55}}],
             "children": [{"type": "Sprite2D", "name": "Dibujo", "props": {"image": "moto.iff", "offset": [-14, -36]}}]},
            {"type": "Camera2D", "name": "Camara", "props": {"target": "Moto", "limits": "map", "offset_x": 80}}
        ]
    }
}

MAIN = '''# Un juego de motos de lado (la prueba de Escenas): la escena nivel.escena; Esc acaba.

import "../fragua.dash"
import "nivel.dash"

# Esc acaba el juego
struct QuitOnEsc: Script
    unused: Int = 0

    func ready(n: Node)
    end

    func process(n: Node, delta: Int)
        if action_just_pressed("quit")
            quit()
        end
    end

    func physics_process(n: Node)
    end

    func on_signal(n: Node, name: String, from: Node, data: Int)
    end
end

Main
    s = open_screen(320, 256, 5, "Moto")
    if s == nil
        Print "The screen does not open"
    else
        s.palette("leds.iff", 0)
        set_view(0, 16, 320, 240)
        set_hud_color(0)
        level = scene_nivel()
        level.add_behavior(QuitOnEsc())
        run(level)
        close_screen(s)
    end
end
'''

if __name__ == "__main__":
    d = sys.argv[1]
    os.makedirs(d, exist_ok=True)
    nivel["tileset"](os.path.join(d, "leds.iff"))
    nivel["nivel"](os.path.join(d, "nivel.fmap"), "leds.iff", int(sys.argv[2]) if len(sys.argv) > 2 else 600)
    moto(os.path.join(d, "moto.iff"))
    json.dump(ESCENA, open(os.path.join(d, "nivel.escena"), "w", encoding="utf-8"), ensure_ascii=False, indent=2)
    open(os.path.join(d, "main.dash"), "w", encoding="utf-8").write(MAIN)
