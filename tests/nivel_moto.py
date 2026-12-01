#!/usr/bin/env python3
"""Un nivel largo de motos de lado para las pruebas de Mapas y Escenas: el tileset de LEDs que hace el editor de mapas
(mp_tileset_led: la paleta LED de Fragua, diez tiles por color, uno por tipo de choque) y un mapa de ANCHO x 14 con la
carretera (suelo, rampas y cuestas), su capa de choques y los objetos (jugador, rival, coches y autobuses).

    python3 tests/nivel_moto.py leds.iff nivel.fmap [ANCHO]

Solo usa la biblioteca estándar (y tests/iff.py y tests/fmap.py).
"""
import os
import runpy
import sys

aqui = os.path.dirname(os.path.abspath(__file__))
iff = runpy.run_path(os.path.join(aqui, "iff.py"))
fmap = runpy.run_path(os.path.join(aqui, "fmap.py"))

COLORES = [0x40FF40, 0x00C8FF, 0xFF3030, 0xFFD000, 0xFF40E0]
SOLIDO, PLATAFORMA, ESCALERA, DANO, SUBE, BAJA, SUBE1, SUBE2, BAJA1, BAJA2 = range(1, 11)


def paleta_led():
    p = [0]
    for c in COLORES:
        r, g, b = (c >> 16) & 255, (c >> 8) & 255, c & 255
        p += [(r * 3 // 10) << 16 | (g * 3 // 10) << 8 | b * 3 // 10, c,
              (r + (255 - r) * 3 // 4) << 16 | (g + (255 - g) * 3 // 4) << 8 | (b + (255 - b) * 3 // 4)]
    return p


def altura(k, lx, ts):
    return {SOLIDO: ts, PLATAFORMA: ts, SUBE: lx + 1, BAJA: ts - lx, SUBE1: (lx + 1) // 2, SUBE2: ts // 2 + (lx + 1) // 2,
            BAJA1: ts - lx // 2, BAJA2: (ts - lx) // 2}.get(k, 0)


def led_en(k, x, y, ts):
    if k == PLATAFORMA:
        return y < ts // 2
    if k == ESCALERA:
        return x == 2 or x >= ts - 4 or y % 8 == 2
    if k == DANO:
        return (x // 4 + y // 4) % 2 == 0
    return ts - y <= altura(k, x, ts)


def tile(k, c, ts=16):
    px = [[0] * ts for _ in range(ts)]
    for y in range(2, ts, 4):
        for x in range(2, ts, 4):
            if led_en(k, x, y, ts):
                px[y][x] = 2 + 3 * c
                for hx, hy in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                    if 0 <= hx < ts and 0 <= hy < ts and px[hy][hx] == 0:
                        px[hy][hx] = 1 + 3 * c
    return px


def tileset(ruta, ts=16):
    tiles = [tile(k, c, ts) for c in range(5) for k in range(1, 11)]
    filas = [[p for t in tiles for p in t[y]] for y in range(ts)]
    iff["escribir"](ruta, ts * len(tiles), ts, 4, filas, paleta_led() + [0] * 240, frja="1 0 %d 6" % ts)


def nivel(ruta, tileset_nombre, ancho):
    alto = 14
    tiles = [0] * (ancho * alto)
    choques = [0] * (ancho * alto)
    objetos = [(2 * 16, 12 * 16, "jugador", "", ""), (8 * 16, 12 * 16, "rival", "", "")]

    def poner(x, y, k, c=0):
        if 0 <= x < ancho:
            tiles[y * ancho + x] = c * 10 + k
            choques[y * ancho + x] = k
    for x in range(ancho):
        poner(x, 12, SOLIDO)
        poner(x, 13, SOLIDO)
    x = 24
    n = 0
    while x + 12 < ancho:
        if n % 3 == 0:      # rampa de un tile, con un coche detrás
            poner(x, 11, SUBE)
            poner(x + 1, 11, SOLIDO)
            poner(x + 2, 11, BAJA)
            objetos.append(((x + 5) * 16, 12 * 16, "coche", "", ""))
        elif n % 3 == 1:    # cuesta suave arriba y abajo, con un autobús
            poner(x, 11, SUBE1)
            poner(x + 1, 11, SUBE2)
            poner(x + 2, 11, SOLIDO)
            poner(x + 3, 11, BAJA1)
            poner(x + 4, 11, BAJA2)
            objetos.append(((x + 7) * 16, 11 * 16, "autobús", "", ""))
        else:               # una joroba rosa
            poner(x, 11, SUBE, 4)
            poner(x + 1, 11, BAJA, 4)
        x += 20
        n += 1
    fmap["escribir"](ruta, ancho, alto, 16, tileset_nombre,
                     [("carretera", 0, True, tiles), ("choques", 1, False, choques)], objetos)


if __name__ == "__main__":
    tileset(sys.argv[1])
    nivel(sys.argv[2], os.path.basename(sys.argv[1]), int(sys.argv[3]) if len(sys.argv) > 3 else 600)
