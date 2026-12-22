#!/usr/bin/env python3
"""Los datos del cartucho leidos de la ROM sin ejecutarla, y las pantallas dibujadas con las mismas reglas que el juego.

    hoyo(n)                los datos del hoyo n: par, metros, contorno, salida, green, bunkers, lagos, arboles, cuestas
    pantalla_titulo()      la VRAM del titulo (0x410C-0x4171)
    pantalla_menu(op)      la VRAM del menu, con la marca en la opcion op (0x418F)
    pantalla_hoyo(n, a)    la VRAM de un hoyo desde arriba (0x623F-0x633B)
    pantalla_green(n, a)   la VRAM de su green (0x6ED9-0x6F5D)
    pantalla_tarjeta(...)  la VRAM de la tarjeta (0x7C80-0x7E9B)
    alturas(), pasos()     el vuelo de cada palo (0x5D60, 0x5C52, 0x5CB0)
    sonidos()              los registros de los siete sonidos
    textos()               los textos, con lo que dice cada caracter

Lo que el juego decide al azar (el sitio del agujero y el viento) va en un Azar.
"""
import os
from math import isqrt

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class Rom:
    def __init__(self, ruta=None):
        if ruta is None:
            ruta = os.path.join(RAIZ, "minigolf.rom")
            if not os.path.exists(ruta):
                ruta = os.path.join(RAIZ, "work", "minigolf.bin")
        with open(ruta, "rb") as f:
            self.b = f.read()

    def m(self, a, n=1):
        return self.b[a - 0x4000:a - 0x4000 + n]

    def u8(self, a):
        return self.b[a - 0x4000]


ROM = Rom()
HOYOS = 0x7717


# ---------------------------------------------------------------- los hoyos

def direcciones():
    """[(datos del hoyo, cuestas)]: dos 0xFE por hoyo."""
    out, a = [], HOYOS
    for _ in range(18):
        ini = a
        while ROM.u8(a) != 0xFE:
            a += 1
        g = a + 1
        a = g
        while ROM.u8(a) != 0xFE:
            a += 1
        a += 1
        out.append((ini, g))
    return out


def hoyo(n):
    ini, g = direcciones()[n - 1]
    a = ini + 4
    h = {"n": n, "dir": ini, "par": ROM.u8(ini), "metros": int("".join(str(x) for x in ROM.m(ini + 1, 3)))}

    def lista(a, k):
        out = []
        while ROM.u8(a) != 0xFF:
            out.append(tuple(ROM.m(a, k)))
            a += k
        return out, a + 1
    h["contorno"], a = lista(a, 2)
    h["relleno"], h["salida"], h["green"] = (tuple(ROM.m(a + 2 * k, 2)) for k in range(3))
    h["bunkers"], a = lista(a + 6, 3)
    h["lagos"], a = lista(a, 3)
    h["pino"] = tuple(ROM.m(a, 2))
    h["arboles"], a = lista(a + 2, 2)
    h["cuestas"], _ = lista(g, 2)
    return h


class Azar:
    """Lo que el juego decide con el azar: dx (-2 a 4) y dy (-5 a 4) del agujero, direccion del viento (1-76) y su
    velocidad en decimas (0-99); en el green, 0-7 columnas de mas de la bola."""

    def __init__(self, dx=0, dy=0, viento=1, velocidad=0):
        self.dx, self.dy, self.viento, self.velocidad = dx, dy, viento, velocidad


# ---------------------------------------------------------------- el pincel

def divide(hl, a):
    """0x4693, con su fallo: si el resto se sale de ocho bits, no resta."""
    c, r = a, 0
    for _ in range(16):
        r = r << 1 | hl >> 15
        hl = hl << 1 & 0xFFFF
        if r > 0xFF:
            r &= 0xFF
            hl |= 1
        elif r >= c:
            r -= c
            hl |= 1
    return hl, r


class Vram:
    def __init__(self, v=None):
        self.v = bytearray(v) if v else bytearray(0x4000)
        self.sat = bytearray([0xBF] * 0x80)

    def llena(self, d, n, x):
        self.v[d:d + n] = bytes([x]) * n

    def copia(self, a, d, n):
        self.v[d:d + n] = ROM.m(a, n)

    def manda_sprites(self):
        self.v[0x3F00:0x3F80] = self.sat

    @staticmethod
    def sitio(y, x):
        return 0x2000 + (x & 0xF8) + (y & 7) + (y >> 3) * 256

    def punto(self, y, x):
        return self.v[self.sitio(y, x)] >> (7 - (x & 7)) & 1

    def apaga(self, y, x):
        self.v[self.sitio(y, x)] &= ~(0x80 >> (x & 7)) & 0xFF

    def texto(self, a, d):
        """0x40C9: hasta la "z"; devuelve lo de detras."""
        while ROM.u8(a) != 0x7A:
            self.v[d] = ROM.u8(a)
            a, d = a + 1, d + 1
        return a + 1

    def mensaje(self, a):
        self.copia(a, 0x3CAA, 17)

    def linea(self, p, q):
        """0x46A5, de p (0xE010) a q (0xE012); puntos (fila, columna)."""
        if q[1] >= p[1]:
            izq, der = p, q
        else:
            izq, der = q, p
        dx, dy = der[1] - izq[1], izq[0] - der[0]
        s = -1 if dy >= 0 else 1
        dy = abs(dy)
        if not max(dx, dy):
            return
        y, x = izq
        largo, corto = (dx, dy) if dx >= dy else (dy, dx)
        paso = 0
        if corto:
            paso = (divide(corto << 8 | 0x1B, largo)[0] & 0xFF) + (256 if dx == dy else 0)   # L trae el 0x1B de 0xE01B
        f = (y if dx >= dy else x) << 8 | 0x80
        for _ in range(largo + 1):
            self.apaga(y, x)
            if dx >= dy:
                x = x + 1 & 0xFF
                f = f + (paso if s == 1 else -paso) & 0xFFFF
                y = f >> 8
            else:
                y = y + s & 0xFF
                f = f + paso & 0xFFFF
                x = f >> 8

    def curva(self, puntos, sin_trazar=None):
        """0x49D1: puntos es toda la lista de 0xE100, con los dos del cierre."""
        for k in range(len(puntos) - 2):
            p1, p2 = puntos[k], puntos[k + 1]
            p3 = puntos[k + 2] if k < len(puntos) - 3 else puntos[1]
            med = [(p1[i] + ((p2[i] - p1[i] & 0xFFFF) >> 1)) & 0xFF for i in (0, 1)]
            med2 = [(p2[i] + ((p3[i] - p2[i] & 0xFFFF) >> 1)) & 0xFF for i in (0, 1)]
            dd = [med2[i] + med[i] - 2 * p2[i] for i in (0, 1)]
            d = [(p2[i] - med[i]) * 32 for i in (0, 1)]
            z = [med[0] << 8, med[1] << 8]
            for b in range(1, 17):
                de = (z[0] >> 8, z[1] >> 8)
                for i in (0, 1):
                    z[i] = z[i] + (2 * b - 1) * dd[i] + d[i] & 0xFFFF
                self.linea((z[0] >> 8, z[1] >> 8), de)

    def rellena(self, y, x):
        """0x6057: apaga la zona de puntos encendidos que toca a (y, x), entre las filas 48 y 191."""
        if not self.punto(y, x):
            return
        pila = [(y, x)]
        while pila:
            y, x = pila.pop()
            if not self.punto(y, x):
                continue
            while x and self.punto(y, x - 1):
                x -= 1
            arr = aba = False
            while True:
                self.apaga(y, x)
                if y != 0x30:
                    p = self.punto(y - 1, x)
                    if p and not arr:
                        pila.append((y - 1, x))
                    arr = p
                if y != 0xBF:
                    p = self.punto(y + 1, x)
                    if p and not aba:
                        pila.append((y + 1, x))
                    aba = p
                x += 1
                if x == 256 or not self.punto(y, x):
                    break

    def dibujo(self, a, y, x, color):
        """0x4500: 16x16 desde a; un byte vacio no toca nada."""
        for col in (0, 1):
            for f in range(16):
                d = ROM.u8(a + 16 * col + f)
                if not d:
                    continue
                s = self.sitio(y + f & 0xFF, x + 8 * col & 0xFF)
                p, c = self.v[s], self.v[s - 0x2000]
                self.v[s] = d
                tinta, fondo = c >> 4, c & 15
                if p == 0xFF:
                    k = tinta
                elif p == 0:
                    k = fondo
                elif d & 0x80:
                    k = fondo if p & 0x80 else tinta
                else:
                    k = tinta if p & 0x80 else fondo
                self.v[s - 0x2000] = color | k


# ---------------------------------------------------------------- titulo y menu

def pantalla_titulo():
    r = Vram()
    v = r.v
    r.llena(0x2600, 0x1200, 0xFF)
    r.copia(0x4E7E, 0x2200, 0x100)
    r.copia(0x4E26, 0x2180, 0x58)
    r.copia(0x4E26, 0x2000, 0x50)
    r.copia(0x4E86, 0x2050, 0x30)
    r.copia(0x4F56, 0x2100, 0x60)
    v[0x3C00:0x3F00] = bytes(range(256)) * 3
    r.llena(0x3C00, 0xC0, 0x20)
    r.llena(0, 0x400, 0xF0)
    r.llena(0x600, 0x1200, 0xF0)
    r.llena(0x3E00, 0x100, 0x20)
    v[0x3000:0x3800] = v[0x2000:0x2800]
    a = 0x4885
    for d in (0x3C4B, 0x3C8B, 0x3E27, 0x3E66, 0x3EC8):
        a = r.texto(a, d)
    a = 0x48CC
    while ROM.u8(a):
        p, n, c = ROM.m(a, 3)
        r.llena(p << 8, n << 8, c)
        a += 3
    r.llena(0x110, 0x40, 0x81)
    r.llena(0x1110, 0x40, 0x81)
    for trazo in trazos_titulo():
        for p, q in zip(trazo, trazo[1:]):
            r.linea(q, p)
    for y, x in rellenos_titulo():
        r.rellena(y, x)
    r.manda_sprites()
    return r


def trazos_titulo():
    """0x48ED: [[(fila, columna)]], un trazo por letra."""
    a, out = 0x48ED, [[]]
    while ROM.u8(a) != 0xFF:
        if not ROM.u8(a):
            out.append([])
            a += 1
            continue
        out[-1].append(tuple(ROM.m(a, 2)))
        a += 2
    return out


def rellenos_titulo():
    return [tuple(ROM.m(0x49C8 + 2 * k, 2)) for k in range(4)]


REGS_ON = bytes([2, 0xC2, 0x0F, 0x7F, 7, 0x7E, 3, 0])


def pantalla_menu(opcion=1):
    r = pantalla_titulo()
    r.copia(0x4E7E, 0x2A00, 0x100)
    r.llena(0x3C00, 0x300, 0x20)
    r.llena(0x800, 0x800, 0xF0)
    r.copia(0x4E76, 0x29D0, 8)
    r.llena(0x900, 8, 0)
    r.llena(0x9D0, 8, 0xB0)
    a = 0x40D7
    for d in (0x3CC7, 0x3D4A, 0x3D8A, 0x3DCA):
        a = r.texto(a, d)
    r.texto(0x48BD, 0x3E48)
    r.v[0x3D08 + 0x40 * opcion] = 0x3A
    return r


def carga_partida(opcion=1):
    """0x424F-0x436F: las letras, los colores y los sprites de la partida."""
    r = pantalla_menu(opcion)
    v = r.v
    v[0x3CC0:0x3F00] = bytes(range(0xC0, 0x100)) + bytes(range(256)) * 2
    r.llena(0x2600, 0x1200, 0xFF)
    for d, n, c in ((0, 0x180, 0xF1), (0x180, 0x180, 0x81), (0x300, 0x180, 0x1E), (0x480, 0x80, 0xE1),
                    (0x500, 0x80, 0x51)):
        r.llena(d, n, c)
    r.copia(0x54AE, 0x2158, 0x28)
    r.copia(0x5306, 0x2480, 0x68)
    r.copia(0x536E, 0x2500, 0x80)
    v[0x2000:0x2050] = v[0x2180:0x21D0]
    v[0x2050:0x2120] = v[0x2208:0x22D8]
    r.llena(0x2120, 8, 0)
    r.llena(0x2128, 8, 0xFF)
    v[0x2130:0x2158] = v[0x2958:0x2980]
    b = v[0x2000:0x2180]
    v[0x2180:0x2300] = b
    v[0x2300:0x2480] = b
    r.copia(0x53EE, 0x3C00, 0xC0)
    r.copia(0x54C6, 0x1800, 0xE0)
    r.copia(0x55A6, 0x1940, 0x80)
    r.llena(0x19C0, 0x60, 0)
    r.copia(0x5626, 0x1A20, 0x60)
    return r


# ---------------------------------------------------------------- la flecha

def parte(d):
    """0x6A73: (cuadrante 1-4, angulo 1-19) de una direccion 1-76."""
    b, a = 0, d
    while True:
        b += 1
        a -= 19
        if a <= 0:
            break
    a += 19
    return b, a if b & 1 else 20 - a


def flecha(r, d):
    """0x6A93: dibuja la flecha con lineas en cuatro caracteres y devuelve sus 32 bytes de sprite."""
    q, ang = parte(d)
    for s in (0x22A8, 0x23A8):
        r.llena(s, 16, 0xFF)
    x0, y0 = ROM.m(0x6B33 + 2 * q, 2)
    lx, ly = ROM.m(0x6B3B + 2 * ang, 2)
    x1 = x0 + (lx if ROM.u8(0x6B2C + q) else -lx)
    y1 = y0 + (ly if ROM.u8(0x6B30 + q) else -ly)
    r.linea((y1 & 0xFF, x1 & 0xFF), (y0, x0))
    t = bytes(x ^ 0xFF for x in r.v[0x22A8:0x22B8] + r.v[0x23A8:0x23B8])
    return t[:8] + t[16:24] + t[8:16] + t[24:]


SITIO_FLECHA = {1: (0, 0), 2: (0, 16), 3: (16, 16), 4: (16, 0)}


# ---------------------------------------------------------------- el hoyo desde arriba

def color_fuera(n):
    return 0xB5 if n >= 10 else 0xB1


def pinta_fuera(r, n):
    """0x4B43."""
    v, s = r.v, r.sitio
    c = color_fuera(n)
    if not v[s(0x30, 0)]:
        return []
    for y in range(0x30, 0xC0):
        for x in range(0, 256, 8):
            a = s(y, x)
            if v[a] == 0xFF and v[a - 0x2000] == 0xB3:
                v[a - 0x2000] = c

    def busca(x, filas):
        """0x4C85 y 0x4CB9: la primera fila con algo en dos caracteres seguidos."""
        for y in filas:
            if v[s(y, x)] != 0xFF or v[s(y, x + 8 & 0xFF)] != 0xFF:
                return y
        return None
    arriba, abajo = range(0x30, 0xC0), range(0xBF, 0x2F, -1)
    pts, x = [], 0
    while True:
        y = busca(x, arriba)
        if y is not None:
            break
        x += 8
    pts += [(y + 8, x - 7), (y - 12, x + 8)]
    x += 8
    while x < 256:
        y = busca(x, arriba)
        if y is not None:
            pts.append((y - 12, x + 8))
        x += 8
    pts.append((pts[-1][0] + 4, pts[-1][1] + 14))
    x = 0xF0
    while True:
        y = busca(x, abajo)
        if y is not None:
            break
        x -= 8
        if x < 0:
            return []
    pts += [(y, x + 21), (y + 12, x + 8)]
    x -= 8
    while True:
        y = busca(x, abajo)
        if y is not None:
            pts.append((y + 12, x + 8))
        x -= 8
        if x == 0:
            break
    pts.append((pts[-1][0] - 7, pts[-1][1] - 7))
    pts = [(a & 0xFF, b & 0xFF) for a, b in pts]
    pts += [pts[0], pts[1]]
    r.curva(pts)
    semillas = []
    for x in range(0, 256, 8):                          # 0x4D4A
        semilla = _vacia(r, x, range(0x30, 0xC0), -1)
        if semilla:
            semillas.append(semilla)
    for x in range(0, 256, 8):
        semilla = _vacia(r, x, range(0xBF, 0x30, -1), 1)
        if semilla:
            semillas.append(semilla)
    for y, x in semillas:
        r.rellena(y, x)
    for k in range(0x600, 0x1800):                      # 0x4CED
        if v[k] & 15 == c & 15:
            v[k + 0x2000] |= 0x55 if k & 1 else 0xAA
    return pts


def _vacia(r, x, filas, atras):
    v, s = r.v, r.sitio
    if v[s(filas[0], x)] != 0xFF:
        return None
    for y in filas:
        a = s(y, x)
        if v[a] != 0xFF:
            v[s(y + atras, x)] = 0xFF
            return y + atras, x
        v[a] = 0
    return None


def pinta_hoyo(r, h, cada=None):
    """0x439B; `cada` se llama con cada parte terminada (para la GIF del dibujo)."""
    fin = cada or (lambda que: None)
    r.llena(0x600, 0x1200, 0xB3)
    r.llena(0x2600, 0x1200, 0xFF)
    fin("vacio")
    r.curva(h["contorno"] + [None])
    fin("contorno")
    r.rellena(*h["relleno"])
    fin("calle")
    r.dibujo(0x4FE6, *h["salida"], 0x20)
    y, x = h["green"]
    r.dibujo(0x4FA6, y, x, 0x20)
    r.dibujo(0x4FC6, y, x + 16, 0x20)
    fin("green")
    for t, y, x in h["bunkers"]:
        a = 0x4FC6 + 0x40 * t
        r.dibujo(a, y, x, 0xE0)
        r.dibujo(a + 32, *((y, x + 16) if t & 1 else (y + 16, x)), 0xE0)
    for t, y, x in h["lagos"]:
        a = 0x5086 + 0x80 * t
        for k, (f, c) in enumerate(((0, 0), (16, 0), (0, 16), (16, 16))):
            r.dibujo(a + 32 * k, y + f, x + c, 0x40)
    fin("trampas")
    r.dibujo(0x45C7, *h["pino"], 0xC0)
    r.dibujo(0x45A7, *h["pino"], 0x60)
    for y, x in h["arboles"]:
        r.dibujo(0x4587, y, x, 0xC0)
        r.dibujo(0x45A7, y, x, 0x60)
    fin("arboles")
    pts = pinta_fuera(r, h["n"])
    fin("fuera")
    return pts


def agujero(h, azar):
    """0x62A2-0x62DE: (fila, columna) de 0xE06B y el centro del green, 0xE07C."""
    y, x = h["green"][0] - 1, h["green"][1] + 4
    return (y + azar.dy & 0xFF, x + azar.dx & 0xFF), (y + 6, x + 7)


def pinta_panel(r, h, azar, jugadores=1):
    v = r.v
    r.llena(0x3C52, 7, 0x24)
    r.llena(0x3C72, 7, 0x24)
    n = h["n"]
    if n >= 10:
        v[0x3C26] = 0x61
        n -= 10
    v[0x3C27] = 0x60 + n
    v[0x3C67] = 0x60 + h["par"]
    for k, c in enumerate("%03d" % h["metros"]):
        v[0x3C43 + k] = 0x60 + int(c)
    # el viento
    v[0x3CBE] = 0x16
    r.v[0x1920:0x1940] = flecha(r, azar.viento)
    f, c = SITIO_FLECHA[parte(azar.viento)[0]]
    r.sat[8:12] = bytes([f, 0xD8 + c, 0x24, 0x0F])
    v[0x3CBB:0x3CBE] = bytes([azar.velocidad // 10, 0x13, azar.velocidad % 10])
    r.mensaje(0x611D)
    v[0x3C12:0x3C14] = ROM.m(0x61F3, 2)
    if jugadores == 2:
        v[0x3C17:0x3C19] = ROM.m(0x61F6, 2)


def pantalla_hoyo(n, azar=None, opcion=1, r=None):
    """0x623F-0x633B: el hoyo listo para dar el primer golpe."""
    azar = azar or Azar()
    r = r or carga_partida(opcion)
    h = hoyo(n)
    pinta_panel(r, h, azar, 2 if opcion > 1 else 1)
    pinta_hoyo(r, h)
    (y, x), _ = agujero(h, azar)
    s = r.sitio(y + 8, x + 7)
    r.v[s - 0x2000] &= 0xF0
    r.apaga(y + 8, x + 7)
    bola = h["salida"][0] - 1, h["salida"][1]
    r.sat[0:4] = bytes([*bola, 0, 0x0F])
    r.sat[15] = 0
    r.sat[16:20] = bytes([y, x, 0x4C, 0x0A])
    r.sat[20:24] = bytes([*(bola if opcion > 1 else (0xBF, 0)), 0, 9])
    r.manda_sprites()
    return r


# ---------------------------------------------------------------- el green

def pinta_cuestas(r, h):
    """0x7569: cuatro flechas, seis, seis y cuatro."""
    for t, d in h["cuestas"]:
        y, x = ((d & 15) + 8) * 8, ((d >> 4) + 5) * 8 & 0xF8
        for f, dx, n in ((0, 0, 4), (3, 0, 4), (1, -8, 6), (2, -8, 6)):
            for k in range(n):
                s = r.sitio(y + 8 * f, x + dx) + 8 * k
                r.copia(0x761A + 8 * t, s, 8)
                r.llena(s - 0x2000, 8, 0xC2)


def mapa_cuestas(h):
    """0x7520: {(fila, columna de caracteres): tipo}; las ultimas tapan a las primeras."""
    m = {}
    for t, d in h["cuestas"]:
        y, x = (d & 15) + 8, (d >> 4) + 5 & 31
        for f, dx, n in ((0, 0, 4), (1, -1, 6), (2, -1, 6), (3, 0, 4)):
            for k in range(n):
                m[y + f, x + dx + k] = t
    return m


def contorno_green():
    return [tuple(ROM.m(0x6EB8 + 2 * k, 2)) for k in range(15)]


def agujero_green(h, azar):
    """0x71FF: (fila, columna) donde se dibuja el agujero, contando desde el caracter."""
    (y, x), (cy, cx) = agujero(h, azar)
    return 0x6A + 8 * (y + 7 - cy) & 0xFF, 0x70 + 8 * (x + 7 - cx) & 0xFF


def pantalla_green(n, azar=None, bola=None, opcion=1, bola2=None, r=None):
    """0x6ED9-0x6F5D: bola es (fila, columna) en el green, y bola2 la del otro."""
    azar = azar or Azar()
    r = r or pantalla_hoyo(n, azar, opcion)
    h = hoyo(n)
    v = r.v
    r.llena(0x2600, 0x1200, 0xFF)
    r.llena(0x600, 0x1200, 0x32)
    r.curva(contorno_green() + [None])
    a = r.sitio(0x40, 0x58)                             # 0x7296
    t = ROM.m(0x72BE, 27)
    for k in range(14):
        n_bytes = t[2 * k]
        r.llena(a, n_bytes, 0)
        a += n_bytes + (t[2 * k + 1] if k < 13 else 0)
    r.rellena(0x3A, 0x78)
    pinta_cuestas(r, h)
    v[0x3CC0:0x3F00] = bytes(range(0xC0, 0x100)) + bytes(range(256)) * 2
    y, x = agujero_green(h, azar)
    for f in range(6):
        s = r.sitio(y + f & 0xFF, x)
        for k in (0, 1):
            v[s + 8 * k] = ROM.u8(0x728A + 2 * f + k)
            v[s + 8 * k - 0x2000] = 0x12
    v[0x3C72:0x3C74] = ROM.m(0x6ED6, 2)
    if opcion > 1:
        v[0x3C77:0x3C79] = ROM.m(0x6ED6, 2)
    r.llena(0x3CBB, 4, 0x24)
    r.llena(0x1920, 32, 0)
    r.sat[15] = r.sat[19] = 0
    r.sat[0:4] = bytes([*(bola or (0xBF, 0)), 0, 0x0F])
    r.sat[20:24] = bytes([*(bola2 or (0xBF, 0)), 0, 9])
    r.manda_sprites()
    return r


# ---------------------------------------------------------------- la tarjeta

def pantalla_tarjeta(uno, dos=None, hasta=18, mejor=72, r=None, filas=None):
    """0x7C80-0x7EB9: los golpes de los dos (None sin jugar); `filas` es cuanto ha subido el panel (0 a 6)."""
    r = r or carga_partida()
    v = r.v
    uno = list(uno) + [None] * (18 - len(uno))
    dos = list(dos or []) + [None] * (18 - len(dos or []))
    r.sat[:] = bytes([0xBF]) * 0x80
    r.manda_sprites()
    r.llena(0x3CC0, 0x240, 0x24)
    r.llena(0x1920, 32, 0)
    r.llena(0x3CAA, 17, 0x24)
    v[0x2800:0x3000] = v[0x2000:0x2800]
    v[0x3000:0x3800] = v[0x2000:0x2800]
    for d, n, c in ((0x800, 0x1000, 0x31), (0x980, 0x180, 0xF1), (0xB00, 0x180, 0x81), (0x1180, 0x180, 0xF1),
                    (0x1300, 0x180, 0x81), (0x780, 0x48, 0x31)):
        r.llena(d, n, c)
    r.copia(0x7F82, 0x2780, 0x48)
    r.texto(0x7F5A, 0x3CE1)
    r.texto(0x7F5A, 0x3CF0)

    def letra(d, c):                                    # 0x7FD9
        k = d & 15
        v[d] = c + (0 if k < 9 else 0x30 if k < 12 else 0x60)

    def dos_cifras(d, n):                               # 0x7EF8
        if not n:
            letra(d, 0x2D)
            return
        letra(d, n % 10)
        if n >= 10:
            t = n // 10
            if t >= 10:
                letra(d - 1, t - 10)
                d -= 1
                t = 1
            letra(d - 1, t)

    def golpes(d, n):                                   # 0x7F2F: devuelve donde queda
        if n is None:
            letra(d + 1, 0x2D)
            return d + 1
        if n >= 10:
            letra(d, 1)
            n -= 10
        letra(d + 1, n)
        return d + 1
    pares = [hoyo(k)["par"] for k in range(1, 19)]
    for k in range(18):
        h = hoyo(k + 1)
        d = 0x3D22 + 32 * (k % 9) + (15 if k >= 9 else 0)
        if k >= 9:
            letra(d - 1, 1)
        letra(d, (k + 1) % 10)
        for i, c in enumerate("%03d" % h["metros"]):
            letra(d + 2 + i, int(c))
        letra(d + 6, h["par"])
        e = golpes(d + 8, uno[k])
        golpes(e + 2, dos[k])
    r.texto(0x7F69, 0x3E63)
    r.texto(0x7F6D, 0x3E72)
    r.texto(0x7F71, 0x3EA1)
    r.texto(0x7F77, 0x3EB1)

    def suma(d, n):                                     # 0x7EDF
        letra(d, n % 10)
        letra(d - 1, n // 10)
    suma(0x3E63 + 5, sum(pares[:9]))
    suma(0x3E72 + 5, sum(pares[9:]))
    dos_cifras(0x3EA1 + 7, 72)

    def s(t):
        return sum(x for x in t if x is not None)
    for d, t in ((0x3E6B, uno[:9]), (0x3E6E, dos[:9]), (0x3E7A, uno[9:]), (0x3E7D, dos[9:]), (0x3EAB, uno),
                 (0x3EAE, dos)):
        dos_cifras(d, s(t))
    # el panel que sube: 12 filas en 0xEB00
    b = bytearray(v[0x3C00:0x3CC0]) + bytes([0x24]) * 0xC1
    b = b + bytes(0x200 - len(b))
    b[0x102:0x111] = v[0x3C2A:0x3C39]
    b[0xE2:0xF1] = v[0x3C0A:0x3C19]
    b[0x148:0x156] = ROM.m(0x7C72, 14)
    b[0x114:0x11D] = ROM.m(0x7C60, 9)
    if hasta == 18:
        b[0x114:0x11D] = ROM.m(0x7C57, 9)
        a1, a2 = s(uno), s(dos)
        mejor = min(x for x in (mejor, a1, a2 or 255) if x)
        if a1 == a2:
            b[0x114:0x11D] = ROM.m(0x7C69, 9)
    dos_cifras(0x3EBD, mejor)
    if filas is not None:
        v[0x3C00:0x3CC0] = b[32 * filas:32 * filas + 0xC0]
    return r


# ---------------------------------------------------------------- el golpe

PALOS = [None] + [ROM.m(0x6818 + 2 * k, 2) for k in range(1, 14)]


def nombre_palo(k):
    return "".join(letra_de(c) for c in PALOS[k])


def alcance(k):
    """0x5C25: puntos con la fuerza entera y en horizontal."""
    return ROM.u8(0x5C24 + k)


def coseno(ang):
    return ROM.u8(0x5C31 + ang)


def pasos_golpe(palo, fuerza, ang, por_cien=100, terreno=3):
    """0x57E5-0x587A, sin lo del bunker: los pasos de un golpe."""
    m = divide(alcance(palo) * fuerza, 0x78)[0] & 0xFF
    p = divide(m * coseno(ang), 0xFF)[0] + 1 & 0xFF
    return divide(p * por_cien, 100)[0] & 0xFF


def alturas(pasos, palo=None):
    """0x5D60 y, con palo, 0x5C52: la altura de cada paso; None desde donde queda quieta."""
    b, c, out = pasos // 3, 0, [0]
    while b >= 3:
        out += list(range(1, b + 1))
        out += [isqrt(b * b - k * k) for k in range(1, b + 1)]
        b >>= 1
        if not c:
            b >>= 1
            c = 1
    resto = pasos - (len(out) - 1)
    out += [0] * (resto - 1 if resto else 0)
    if palo:
        f = ROM.u8(0x5C44 + palo)
        out = [(divide(x * f, 0x38)[0]) & 0xFF for x in out]
    return out


def muestra(ang):
    """0x5DDC: la cuenta de pasos de cada angulo."""
    a = 0x5DDC
    for _ in range(ang):
        while ROM.u8(a) != 0xFF:
            a += 1
        a += 1
    out = []
    while ROM.u8(a) != 0xFF:
        out.append(ROM.u8(a))
        a += 1
    return out


SENTIDO = {1: (-1, -1), 2: (1, -1), 3: (1, 1), 4: (-1, 1)}


def pasos(d, n=150):
    """0x5C80 y 0x5CB0: los (columnas, filas) de cada paso en la direccion d."""
    q, ang = parte(d)
    dx, dy = SENTIDO[q]
    dy = 0 if ang == 1 else dy
    dx = 0 if ang == 19 else dx
    m = muestra(ang)
    k, out = 0, []
    c = max(m[0] - 1, 0)
    for _ in range(n):
        toca = c == 0
        if ang < 11:
            out.append((dx, dy if toca else 0))
        else:
            out.append((dx if toca else 0, dy))
        if toca:
            k = (k + 1) % len(m)
            c = max(m[k] - 1, 0)
        else:
            c -= 1
    return out


# ---------------------------------------------------------------- sonido

SONIDOS = ["golpe", "agua", "toque", "arena", "dentro", "boton", "cambio"]


def sonidos():
    """{nombre: los 14 registros del PSG}, 0x69F9."""
    return {n: ROM.m(0x69F9 + 14 * k, 14) for k, n in enumerate(SONIDOS)}


# ---------------------------------------------------------------- textos

def letra_de(c):
    """Las letras de la partida: tres juegos iguales de 48 (blanco, rojo y sobre gris) y los signos."""
    c %= 0x30
    if c < 10:
        return str(c)
    if c in (0x13, 0x1A):                               # en el hueco de la J y de la Q
        return ".m"[c == 0x1A]
    if c < 0x24:
        return chr(55 + c)
    return {0x24: " ", 0x27: "?", 0x2B: "+", 0x2D: "-", 0x2E: "."}.get(c, "[%02X]" % c)


def ascii_de(c):
    """Las letras del titulo y del menu, casi ASCII."""
    return {0x21: "(C)", 0x4A: "."}.get(c, "" if 0x22 <= c <= 0x29 else chr(c))


# (direccion, cuantos o 0 si acaba en "z", ascii, donde sale)
TEXTOS = [
    (0x488E, 0, 1, "titulo"), (0x4897, 0, 1, "titulo"), (0x48A9, 0, 1, "titulo"), (0x48BD, 0, 1, "titulo"),
    (0x40D7, 0, 1, "menu"), (0x40E8, 0, 1, "menu"), (0x40F4, 0, 1, "menu"), (0x4100, 0, 1, "menu"),
    (0x5411, 3, 0, "panel"), (0x5434, 1, 0, "panel, tras la distancia"), (0x5451, 3, 0, "panel"),
    (0x5418, 5, 0, "panel"), (0x5438, 4, 0, "panel"), (0x5458, 4, 0, "panel"),
    (0x611D, 17, 0, "mientras dibuja el hoyo"), (0x6809, 17, 0, "elegir palo"), (0x6B63, 17, 0, "elegir direccion"),
    (0x6CD7, 17, 0, "elegir fuerza"),
    (0x665F, 0, 0, "donde ha caido"), (0x666B, 0, 0, "donde ha caido"), (0x6676, 0, 0, "donde ha caido"),
    (0x667F, 0, 0, "donde ha caido"), (0x5EED, 17, 0, "al agua"), (0x5EFE, 17, 0, "al agua"),
    (0x5F0F, 17, 0, "fuera de limites"), (0x65BD, 17, 0, "dentro sin pasar por el green"),
    (0x66C6, 17, 0, "de un golpe"), (0x66D7, 17, 0, "de un golpe"),
    *[(0x743F + 17 * k, 17, 0, "resultado del hoyo") for k in range(8)],
    (0x74F7, 17, 0, "demasiados golpes"), (0x743A, 0, 0, "resultado: en el par"),
    (0x659B, 17, 0, "match play"), (0x65AC, 17, 0, "match play"), (0x719D, 17, 0, "match play"),
    (0x64C8, 17, 0, "final de dos jugadores"), (0x64D9, 17, 0, "empate en match play"), (0x673D, 17, 0, "final"),
    (0x7F69, 0, 0, "tarjeta"), (0x7F6D, 0, 0, "tarjeta"), (0x7F71, 0, 0, "tarjeta"), (0x7F77, 0, 0, "tarjeta"),
    (0x7C60, 9, 0, "tarjeta, tras el hoyo 9"), (0x7C57, 9, 0, "tarjeta, tras el 18"),
    (0x7C69, 9, 0, "tarjeta, tras el 18, si empatan"), (0x7C72, 14, 0, "tarjeta"),
]


def textos():
    out = []
    for a, n, asc, que in TEXTOS:
        t, k = "", 0
        while (k < n) if n else ROM.u8(a + k) != 0x7A:
            t += (ascii_de if asc else letra_de)(ROM.u8(a + k))
            k += 1
        out.append((a, " ".join(t.split()), que))
    return out


def traducciones():
    """{direccion: (original, castellano, ingles)} de tools/traducciones.tsv."""
    out = {}
    with open(os.path.join(RAIZ, "tools", "traducciones.tsv"), encoding="utf-8") as f:
        for ln in f.read().splitlines():
            if ln and not ln.startswith("#"):
                a, o, es, en = ln.split("\t")
                out[int(a, 16)] = (o, es, en)
    return out


if __name__ == "__main__":
    for t in textos():
        print("%04X %r %s" % t)
    for n in range(1, 19):
        h = hoyo(n)
        print(n, "%04X" % h["dir"], h["par"], h["metros"], len(h["contorno"]), h["bunkers"], h["lagos"], h["cuestas"])
    for k in range(1, 14):
        print(nombre_palo(k), alcance(k), max(alturas(alcance(k), k)))
