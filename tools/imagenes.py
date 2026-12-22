#!/usr/bin/env python3
"""Las imagenes de la web, dibujadas desde la ROM con tools/formatos.py (cotejado con el cartucho en
tests/test_formatos.py) y pintadas con la paleta de tools/vdp.py.

    titulo, menu           las dos primeras pantallas (x2; _1x1)
    hoyo_NN                los 18 hoyos desde arriba (1:1), con el agujero en medio y sin viento
    green_NN               los 18 greens de cerca (1:1), con el agujero en medio
    tarjeta                la tarjeta de una partida (x2; _1x1)
    sprites                la bola en sus siete tamanos, las sombras, las salpicaduras y la bandera (x3; _1x1)
    flechas                las 76 flechas de apuntar, que el juego dibuja con lineas (x2; _1x1)
    dibujos                arboles, green, salida, bunkers y lagos (x3; _1x1)
    efectos                los seis dibujos del efecto (x4; _1x1)
    cuestas                las cuatro flechas de las cuestas (x4; _1x1)
    letras                 los caracteres de la partida con sus colores (x2; _1x1)
    vuelos                 la altura de la bola en cada paso con cada palo y toda la fuerza (x2; _1x1)

Las GIF las hace tools/escenas.py.

Uso: imagenes.py <carpeta>
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import escenas  # noqa: E402
import formatos as F  # noqa: E402
import vdp  # noqa: E402


def lienzo(w, h, fondo=1):
    from PIL import Image
    return Image.new("RGB", (w, h), vdp.PALETA[fondo])


def guarda_doble(im1, sal, nombre, escala):
    from PIL import Image
    im1.save(os.path.join(sal, nombre + "_1x1.png"))
    im1.resize((im1.width * escala, im1.height * escala), Image.NEAREST).save(os.path.join(sal, nombre + ".png"))


def pantalla(r):
    return vdp.imagen(bytes(r.v), F.REGS_ON, escala=1).convert("RGB")


def dibujo16(px, d, color, x, y, fondo=None):
    for c in range(len(d) // 16):
        for f in range(16):
            for k in range(8):
                if d[16 * c + f] & (0x80 >> k):
                    px[x + 8 * c + k, y + f] = vdp.PALETA[color]
                elif fondo:
                    px[x + 8 * c + k, y + f] = vdp.PALETA[fondo]


def pantallas(sal):
    guarda_doble(pantalla(F.pantalla_titulo()), sal, "titulo", 2)
    guarda_doble(pantalla(F.pantalla_menu(1)), sal, "menu", 2)
    for n in range(1, 19):
        r = F.pantalla_hoyo(n)
        pantalla(r).save(os.path.join(sal, "hoyo_%02d.png" % n))
        pantalla(F.pantalla_green(n, r=r)).save(os.path.join(sal, "green_%02d.png" % n))
    r = F.carga_partida()
    r.v[0x3C31:0x3C34] = escenas.MARCADOR
    guarda_doble(pantalla(F.pantalla_tarjeta(escenas.TARJETA, r=r, filas=6)), sal, "tarjeta", 2)


def sprites(sal):
    im = lienzo(7 * 20 + 4, 64, 3)
    px = im.load()
    for k in range(7):
        dibujo16(px, F.ROM.m(0x54C6 + 32 * k, 32), 15, 4 + 20 * k, 4)
    for k in range(4):
        dibujo16(px, F.ROM.m(0x55A6 + 32 * k, 32), 1, 4 + 20 * k, 24)
    for k, c in enumerate((15, 15, 10)):
        dibujo16(px, F.ROM.m(0x5626 + 32 * k, 32), c, 4 + 20 * k, 44)
    guarda_doble(im, sal, "sprites", 3)


def flechas(sal):
    im = lienzo(19 * 18 + 2, 4 * 18 + 2, 3)
    px = im.load()
    r = F.Vram()
    for d in range(1, 77):
        dibujo16(px, F.flecha(r, d), 1, 2 + 18 * ((d - 1) % 19), 2 + 18 * ((d - 1) // 19))
    guarda_doble(im, sal, "flechas", 2)


def dibujos(sal):
    """Cada uno puesto en una pantalla de calle vacia con la rutina del juego (0x4500)."""
    r = F.Vram()
    r.v[0x3C00:0x3F00] = bytes(range(256)) * 3
    r.llena(0, 0x1800, 0x33)
    r.sat[0] = 0xD0
    r.manda_sprites()
    x = 8
    for a, c in ((0x4587, 0xC0), (0x45C7, 0xC0)):
        r.dibujo(a, 8, x, c)
        r.dibujo(0x45A7, 8, x, 0x60)
        x += 24
    r.dibujo(0x4FA6, 8, x, 0x20)
    r.dibujo(0x4FC6, 8, x + 16, 0x20)
    r.dibujo(0x4FE6, 8, x + 40, 0x20)
    x = 8
    for t in range(1, 5):
        a = 0x4FC6 + 0x40 * t
        r.dibujo(a, 32, x, 0xE0)
        r.dibujo(a + 32, *((32, x + 16) if t & 1 else (48, x)), 0xE0)
        b = 0x5086 + 0x80 * t
        for k, (f, c) in enumerate(((0, 0), (16, 0), (0, 16), (16, 16))):
            r.dibujo(b + 32 * k, 72 + f, x + c, 0x40)
        x += 40
    guarda_doble(pantalla(r).crop((0, 0, 168, 112)), sal, "dibujos", 3)


def tira(sal, nombre, a, n, tinta, fondo):
    im = lienzo(n * 12 + 4, 16, fondo)
    px = im.load()
    for k in range(n):
        for f in range(8):
            for b in range(8):
                if F.ROM.u8(a + 8 * k + f) & (0x80 >> b):
                    px[4 + 12 * k + b, 4 + f] = vdp.PALETA[tinta]
    guarda_doble(im, sal, nombre, 4)


def letras(sal):
    """Los 192 caracteres del primer tercio que usan las seis filas de arriba."""
    r = F.carga_partida()
    im = lienzo(32 * 9 + 1, 6 * 9 + 1, 5)
    px = im.load()
    for n in range(192):
        for f in range(8):
            p, c = r.v[0x2000 + 8 * n + f], r.v[8 * n + f]
            for b in range(8):
                v = c >> 4 if p & (0x80 >> b) else c & 15
                px[1 + 9 * (n % 32) + b, 1 + 9 * (n // 32) + f] = vdp.PALETA[v or 1]
    guarda_doble(im, sal, "letras", 2)


def vuelos(sal):
    """Uno debajo de otro: un punto por paso; las letras del nombre, las del juego."""
    im = lienzo(150, 13 * 46 + 4)
    px = im.load()
    r = F.carga_partida()
    for k in range(1, 14):
        suelo = 46 * k
        for i, c in enumerate(F.PALOS[k]):
            for f in range(8):
                for b in range(8):
                    if r.v[0x2000 + 8 * (c - 0x30) + f] & (0x80 >> b):
                        px[2 + 8 * i + b, suelo - 8 + f] = vdp.PALETA[15]
        pasos = F.pasos_golpe(k, 120, 1)
        for x in range(pasos):
            px[24 + x, suelo] = vdp.PALETA[3]
        for x, h in enumerate(F.alturas(pasos, k)):
            px[24 + x, suelo - 1 - h] = vdp.PALETA[15 if h else 11]
    guarda_doble(im, sal, "vuelos", 2)


if __name__ == "__main__":
    s = sys.argv[1]
    pantallas(s)
    for f in (sprites, flechas, dibujos, letras, vuelos):
        f(s)
    tira(s, "efectos", 0x574C, 6, 4, 15)
    tira(s, "cuestas", 0x7622, 4, 12, 2)
