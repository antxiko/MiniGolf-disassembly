#!/usr/bin/env python3
"""El jugador de las GIF: calcula cada golpe con las reglas del listado y pulsa las teclas que hacen falta.

vuela()   el golpe del campo, paso a paso, como 0x57A4-0x59BA: alcance del palo, coseno del angulo, alturas, rodadura,
          viento a la mitad del vuelo, arboles, bunkers, agua y lo de fuera. Lo unico que no se sabe antes de pegar es
          el tanto por ciento al azar (91 a 100): se calculan los dos extremos y el medio.
patea()   el golpe del green, como 0x6F9D-0x7064: frenado, cuestas, bordes, roce y salto del agujero. No hay azar.
Jugador   elige con ellas direccion, palo y fuerza, y contesta a cada pantalla del juego en la direccion en que el
          juego lee los mandos; no va por tiempo.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import formatos as F  # noqa: E402
from cartucho_run import pulsa  # noqa: E402

TERRENO = {1: 8, 2: 7, 12: 6, 6: 5, 11: 4, 3: 3, 4: 2, 14: 1}


def terreno(v, y, x):
    """0x5E49: lo que hay debajo de la bola."""
    y, x = y + 9 & 0xFF, x + 7 & 0xFF
    s = 0x2000 + (x & 0xF8) + (y & 7) + (y >> 3) * 256
    c = v[s - 0x2000]
    return TERRENO.get(c >> 4 if v[s] >> (7 - (x & 7)) & 1 else c & 15, 0)


def fuera(v, y, x):
    """0x6014: los ocho puntos de alrededor, a cuadritos."""
    y, x = y + 9 & 0xFF, x + 7 & 0xFF
    t = F.ROM.m(0x6047, 16)
    b = 0
    for k in range(8):
        y, x = y + t[2 * k + 1] & 0xFF, x + t[2 * k] & 0xFF     # cada uno, desde el anterior: dan la vuelta
        s = 0x2000 + (x & 0xF8) + (y & 7) + (y >> 3) * 256
        b = b << 1 | (v[s] >> (7 - (x & 7)) & 1)
    return b in (0xAA, 0x55)


def gira_viento(d, viento, velocidad):
    """0x5F37-0x5F92."""
    a = viento - d
    if a < 0:
        a += 76
    atras = a >= 38
    if atras:
        a = 76 - a
    if a >= 19:
        a = 38 - a
    b = min(max(F.divide(a * velocidad, 18)[0] & 0xFF, 1), 7)
    if not atras:
        d += b
        return d if d < 77 else d - 75
    d -= b
    return d if d > 0 else d + 75


def ruedo(alt, palo, pasos):
    """0x5889-0x58DF: los pasos del final que los hierros no ruedan."""
    m = pasos - 1
    while m > 0 and alt[m] == 0:
        m -= 1
    if palo >= 11 or palo in (1, 3):
        return 0
    return (11 - palo) * (pasos - m) // 12


def vuela(v, bola, d, palo, fuerza, viento=(1, 0), por_cien=95, atras=False, bota=False, agujero=None):
    """El camino de la bola: ([(fila, columna, altura)], como acaba): "" si se queda parada en el campo."""
    y, x = bola
    q, ang = F.parte(d)
    pasos = F.pasos_golpe(palo, fuerza, ang, por_cien)
    alt = F.alturas(pasos, palo)
    alt += [None] * (pasos + 1 - len(alt))
    for k in range(ruedo(alt, palo, pasos)):
        alt[pasos - k] = "atras" if atras else None
    tabla, camino = F.pasos(d, 256), []
    mitad = pasos >> 1
    for k in range(max(pasos, 1)):
        h = alt[k + 1]
        dx, dy = tabla[k]
        if h is not None:
            if h == "atras":
                x, y, h = x - dx & 0xFF, y - dy & 0xFF, 0
            else:
                x, y = x + dx & 0xFF, y + dy & 0xFF
            camino.append((y, x, h))
            t = terreno(v, y - h & 0xFF, x)
            if (t == 5 or (t == 6 and 5 <= h < 16)) and terreno(v, y, x) in (5, 6):
                return camino, "arbol"
            if h == 0 and not (palo == 3 and pasos >= 3 and k + 1 < 3):
                if fuera(v, y, x):
                    return camino, "fuera"
                t = terreno(v, y, x)
                if t == 2 and bota:                    # 0x5A2D: solo una vez
                    bota = False
                elif t in (1, 2):
                    return camino, ("bunker", "agua")[t - 1]
        if (y, x) == agujero and h is not None and h < 8 and alt[k + 2:k + 3] not in ([], [None]):
            return camino, "bandera"                    # 0x596B: sale hacia cualquier lado
        mitad -= 1
        if mitad == 0 and palo not in (1, 3):
            d = gira_viento(d, *viento)
            tabla = F.pasos(d, 256)
        if x in (0, 0xE0) or y in (0x28, 0xB7):
            return camino, "fuera"
    return camino, ""


def en_el_green(h, y, x):
    """0x63AE-0x63CE."""
    return abs(x + 7 - h["green"][1] - 11) < 12 and abs(y + 7 - h["green"][0] - 5) < 8


def elige_golpe(v, h, bola, agujero, viento, lie):
    """El golpe que, con 91, 95 y 100 por cien, acaba siempre bien y mas cerca del agujero. No mira si da en la
    bandera: eso se deja a la suerte."""
    mejor = None
    dy, dx = agujero[0] - bola[0], agujero[1] - bola[1]
    for d in range(1, 77):
        (sx, sy), (q, ang) = F.SENTIDO[F.parte(d)[0]], F.parte(d)
        if sx * dx < 0 and sy * dy < 0:
            continue
        for palo in (2, 3) if lie == 1 else range(2, 14):
            for fuerza in range(24, 121, 4):
                peor = 0
                for pc in (95, 91, 100):
                    camino, fin = vuela(v, bola, d, palo, fuerza, viento, pc)
                    if fin or not camino:
                        peor = 999
                        break
                    y, x, _ = camino[-1]
                    r = abs(y - agujero[0]) + abs(x - agujero[1]) + (0 if en_el_green(h, y, x) else 12)
                    r += 6 if terreno(v, y, x) in (4, 5, 6) else 0
                    peor = max(peor, r)
                    if mejor and peor >= mejor[0]:
                        break
                if mejor is None or peor < mejor[0]:
                    mejor = (peor, d, palo, fuerza)
    return mejor[1:]


# ---------------------------------------------------------------- el green

def negro(v, y, x):
    return terreno(v, y, x) == 8


def pisa(v, y, x):
    """0x70CF."""
    return negro(v, y + 1, x) + negro(v, y + 1, x + 1)


CORTES = F.ROM.m(0x7712, 4)


def roza(d, y, x, centro):
    """0x7693-0x76E7: la direccion nueva tras rozar el agujero; centro es (0xE07C, 0xE07D)."""
    c = 1 + (x > centro[1]) + 2 * (y > centro[0])
    if c & 1:
        d = {1: 76, 76: 1}.get(d, d)
    if d >= CORTES[c - 1]:
        d += 9
        return d if d < 77 else d - 75
    d -= 9
    return d if d > 0 else d + 75


def patea(v, cuestas, centro, bola, d, fuerza, sucesos=None):
    """El camino en el green y si entra. fuerza es 184 menos la fila de la barra.
    En sucesos se apuntan "roza", "salta" y "cuesta"."""
    sucesos = [] if sucesos is None else sucesos
    y, x = bola
    q, ang = F.parte(d)
    pasos = F.divide(fuerza * F.coseno(ang), 0xFF)[0] + 1 & 0xFF
    tabla, camino = F.pasos(d, 256), []
    b, k = max(pasos, 1), 0
    freno, cuenta, tira, dentro, salta = max(9 - (pasos >> 3 & 31), 0), 8, 12, 0, True
    while b:
        dx, dy = tabla[k]
        x, y = x + dx, y + dy
        camino.append((y, x))
        c = pisa(v, y, x)
        if c:
            dentro = c
            b = max(b - 1, 1)
        elif dentro:
            q, ang = F.parte(d)
            viejo = F.SENTIDO[q][0] if ang != 19 else 0, F.SENTIDO[q][1] if ang != 1 else 0
            d = roza(d, y, x, centro)
            if salta:
                x, y = x - viejo[0], y - viejo[1]
            tabla = F.pasos(d, 256)
            sucesos.append("salta" if salta and b >= 15 else "roza")
            if salta and b >= 15:
                salta = False
            dentro = 0
        k += 1
        t = cuestas.get(((y + 9 & 0xFF) >> 3, (x + 7 & 0xFF) >> 3), 0)
        if t:
            tira -= 1
            if tira == 0:
                sucesos.append("cuesta")
                d = gira_viento(d, (0xEE + 19 * t) & 0xFF, freno)
                tabla = F.pasos(d, 256)
                tira = 12
        if x < 8:                                      # por la izquierda no se para
            x += 1
        elif x >= 0xDE:
            return camino, False
        if y < 0x28 or y >= 0xB3:
            return camino, False
        cuenta -= 1
        if cuenta == 0:
            cuenta, freno = 8, min(freno + 1, 9)
        b -= 1
    return camino, bool(pisa(v, y, x))


def elige_putt(v, cuestas, centro, bola):
    """Entre los que entran, el que mas se parece a apuntar al agujero con la fuerza justa; si no, el que mas acerca."""
    y, x = bola
    cy, cx = centro
    mejor = None
    for d in range(1, 77):
        sx, sy = F.SENTIDO[F.parte(d)[0]]
        if sx * (cx - x) < -30 or sy * (cy - y) < -30:
            continue
        for fuerza in range(2, 119):
            camino, entra = patea(v, cuestas, centro, bola, d, fuerza)
            fy, fx = camino[-1]
            r = (0 if entra else 1000 + abs(fy - cy) + abs(fx - cx), len(camino))
            if mejor is None or r < mejor[0]:
                mejor = (r, d, fuerza)
    return mejor[1:]


# ---------------------------------------------------------------- el que pulsa

class Jugador:
    """Se cuelga de g.vigila: en cada lectura de los mandos pone las teclas que tocan.

    plan(g) -> (direccion, palo, fuerza) en el campo; plan_green(g) -> (direccion, fuerza) en el green.
    """

    def __init__(self, g, opcion=1, plan=None, plan_green=None, efecto=3):
        self.g, self.opcion, self.plan, self.plan_green, self.efecto = g, opcion, plan, plan_green, efecto
        self.golpe, self.golpes = None, []
        self.espera_boton, self.contesta = 0, "der"
        g.vigila = self.vigila

    def bola(self):
        return self.g.mem[0xE056], self.g.mem[0xE057]

    def calcula(self):
        g = self.g
        h = F.hoyo(g.mem[0xE081])
        if self.plan:
            r = self.plan(g)
            if r:
                return r
        return elige_golpe(g.vdp.vram, h, self.bola(), (g.mem[0xE06B], g.mem[0xE06C]),
                           (g.mem[0xE08F], g.mem[0xE062]), g.mem[0xE06A])

    def calcula_green(self):
        g = self.g
        if self.plan_green:
            r = self.plan_green(g)
            if r:
                return r
        h = F.hoyo(g.mem[0xE081])
        return elige_putt(g.vdp.vram, F.mapa_cuestas(h), (g.mem[0xE07C], g.mem[0xE07D]), self.bola())

    def vigila(self, pc):
        g, m = self.g, self.g.mem
        if pc == 0x4D1F or pc == 0x4218:
            pulsa(g, [])
        if pc == 0x4183:
            pulsa(g, ["espacio"])
        elif pc == 0x6722:
            self.espera_boton = 0
        elif pc == 0x672C:                             # GAME OVER, tambien
            self.espera_boton += 1
            pulsa(g, ["espacio"] if self.espera_boton > 1500 else [])
        elif pc == 0x7EBF:                             # la tarjeta se deja ver un rato
            self.espera_boton += 1
            pulsa(g, ["espacio"] if self.espera_boton > 4000 else [])
        elif pc == 0x7ECB:
            self.espera_boton = 0
        elif pc == 0x4218:
            pulsa(g, ["espacio"] if m[0xE0A1] == self.opcion else ["abajo"])
        elif pc == 0x6775:                             # el palo: se calcula el golpe
            if self.golpe is None:
                d, palo, fuerza = self.calcula()
                self.golpe = [d, palo, fuerza]
        elif pc == 0x679F:
            palo = self.golpe[1]
            pulsa(g, ["espacio"] if m[0xE055] == palo else ["arriba"] if m[0xE055] < palo else ["abajo"])
        elif pc == 0x6B74 and m[0xE055] == 15:
            d, fuerza = self.calcula_green()
            self.golpe = [d, 15, fuerza]
        elif pc == 0x6BCA:
            falta = (self.golpe[0] - m[0xE05A]) % 76
            pulsa(g, ["espacio"] if not falta else ["der"] if falta < 19 else ["abajo"] if falta < 38 else
                  ["arriba"] if falta < 58 else ["izq"])
        elif pc == 0x6D75:                             # la barra: la fila esta en 0xE002
            if m[0xE055] != 15 and m[0xE090] != self.efecto:
                pulsa(g, ["abajo"] if self.efecto == 6 else ["der"] if m[0xE090] < self.efecto else ["izq"])
            else:
                pulsa(g, ["espacio"] if m[0xE002] == 0xB8 - self.golpe[2] else [])
        elif pc in (0x57A4, 0x6F8B):
            self.golpes.append((m[0xE081], m[0xE071], *self.bola(), *self.golpe))
            self.golpe = None
        elif pc == 0x7196:
            self.espera_boton = 0
        elif pc == 0x7172:                             # la pregunta se deja leer
            self.espera_boton += 1
            pulsa(g, [self.contesta] if self.espera_boton > 1500 else [])
