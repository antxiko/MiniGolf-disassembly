#!/usr/bin/env python3
"""Las GIF: el cartucho corriendo en tools/cartucho_run.py y jugado por tools/guion.py, que calcula los golpes.

    titulo         el titulo dibujandose con lineas (0x484D)
    dibujo_hoyo    el hoyo 1 dibujandose (0x439B-0x4B43)
    partida        el hoyo 1 entero, sin tocar nada
    partida_18     el hoyo 18 entero, un par 5 (la partida empieza ahi: 0xE07F, 0xE081 y 0xE082)
    agua           al agua en el hoyo 8, el mensaje y como sale
    bota           el W1 bota en el agua en el hoyo 8; el numero al azar de 0x5A3B se elige en la RAM (0xE000)
    fuera          fuera de limites en el hoyo 1
    arbol          la bola da en un arbol en el hoyo 1
    bunker         a un bunker en el hoyo 8, y de ahi al green
    atras          el efecto hacia atras, con un hierro, en el hoyo 2
    roza, salta    un golpe del green que roza el agujero y gira, y otro que salta por encima
    hoyo_en_uno    el hoyo 4 de la partida de 18 hoyos, jugada desde el principio: de un golpe, sin tocar nada
    match          match play: el contrario da la bola por buena y el hoyo decide; la ventaja se pone en la RAM (0xE074)
    tarjeta        la tarjeta de la partida de 18 hoyos (`TARJETA`), puesta en la RAM (0xE901)

Uso: escenas.py <carpeta> [nombre...]
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import formatos as F  # noqa: E402
import guion  # noqa: E402
import vdp  # noqa: E402
from cartucho_run import CICLOS_CUADRO, Cartucho, pulsa  # noqa: E402

# los golpes de los 18 hoyos de la partida jugada por tools/guion.py sin tocar nada
TARJETA = [3, 3, 3, 1, 3, 3, 3, 2, 2, 3, 5, 3, 3, 2, 3, 3, 2, 4]
MARCADOR = bytes([0x2D, 2, 1])                       # su SCORE: -21
HOYO_BOTA = 8


def foto(g):
    return vdp.imagen(bytes(g.vdp.vram), bytes(g.vdp.regs), escala=1)


def hasta(g, *pcs):
    while g.pc not in pcs:
        g.paso()
    g.ciclos %= CICLOS_CUADRO                           # el cuadro que se grabe empieza aqui


def al_hoyo(g, n):
    hasta(g, 0x623F)
    d = F.direcciones()[n - 1][0]
    g.mem[0xE07F], g.mem[0xE080] = d & 255, d >> 8
    g.mem[0xE081] = g.mem[0xE082] = n


def empieza(n=1, opcion=1, **k):
    """Del encendido al primer golpe del hoyo n."""
    g = Cartucho()
    g.arranca()
    j = guion.Jugador(g, opcion, **k)
    hasta(g, 0x623F)
    if n > 1:
        al_hoyo(g, n)
    hasta(g, 0x633B)
    return g, j


def graba(g, sal, nombre, fin, cada=3, tras=60, tope=12000):
    """Un cuadro de cada `cada`, hasta que el programa pase por alguna direccion de fin, y `tras` cuadros mas."""
    gif, visto = vdp.Gif(), []
    antes = g.vigila

    def vigila(pc):
        if antes:
            antes(pc)
        if pc in fin:
            visto.append(pc)
    g.vigila = vigila
    n = 0
    while n < tope and (not visto or tras > 0):
        for _ in range(cada):
            g.un_cuadro()
        n += cada
        if visto:
            tras -= cada
        gif.pon(foto(g), cada)
    assert visto, nombre
    gif.guarda(os.path.join(sal, nombre + ".gif"))
    print(nombre, len(gif), "imagenes", n, "cuadros; par mas", g.mem[0xE074], "tarjeta",
          [x for x in g.mem[0xE901:0xE913] if x != 255])


def titulo(sal):
    g = Cartucho()
    g.arranca()
    hasta(g, 0x484D)
    graba(g, sal, "titulo", (0x4174,), 1, 90)


def dibujo_hoyo(sal):
    g = Cartucho()
    g.arranca()
    guion.Jugador(g)
    hasta(g, 0x439B)
    graba(g, sal, "dibujo_hoyo", (0x633B,), 6, 60)


def partida(sal):
    g, _ = empieza(1)
    graba(g, sal, "partida", (0x71CD,), 4, 60)


def partida_18(sal):
    g, _ = empieza(18)
    graba(g, sal, "partida_18", (0x71CD,), 4, 60)


def busca(g, quiere, palos, fuerzas=range(120, 39, -8), viento=None):
    """El golpe que acaba en `quiere` con mas tantos por ciento de los diez posibles (91 a 100)."""
    m = g.mem
    v, bola, vi = g.vdp.vram, (m[0xE056], m[0xE057]), (m[0xE08F], m[0xE062])
    mejor = (0, ())
    for palo in palos:
        for fuerza in fuerzas:
            for d in range(1, 77):
                if guion.vuela(v, bola, d, palo, fuerza, vi, 95)[1] == quiere:
                    n = sum(guion.vuela(v, bola, d, palo, fuerza, vi, pc)[1] == quiere for pc in range(91, 101))
                    if n == 10:
                        return d, palo, fuerza
                    mejor = max(mejor, (n, (d, palo, fuerza)))
    if not mejor[0]:
        raise SystemExit("no hay golpe: " + quiere)
    return mejor[1]


def primero(quiere, palos, **k):
    return lambda g: busca(g, quiere, palos, **k) if g.mem[0xE071] == 1 else None


def agua(sal):
    g, _ = empieza(8, plan=primero("agua", range(4, 11)))
    graba(g, sal, "agua", (0x639E,), 4, 40)


def bota(sal):
    def plan(g):
        m = g.mem
        v, b, vi = g.vdp.vram, (m[0xE056], m[0xE057]), (m[0xE08F], m[0xE062])
        mejor = (0, ())
        for fuerza in (120, 118, 116):
            for d in range(1, 77):
                n = sum(guion.vuela(v, b, d, 13, fuerza, vi, pc)[1] == "agua" and
                        not guion.vuela(v, b, d, 13, fuerza, vi, pc, bota=True)[1] for pc in range(91, 101))
                mejor = max(mejor, (n, (d, 13, fuerza)))
        print("bota: vale para", mejor[0], "de los diez tantos por ciento", mejor[1])
        return mejor[1]
    g, j = empieza(HOYO_BOTA, plan=plan)
    antes = g.vigila

    def vigila(pc):
        antes(pc)
        if pc == 0x5A3B:
            g.mem[0xE000] = g.mem[0xE001] = 0
    g.vigila = vigila
    graba(g, sal, "bota", (0x639E,), 3, 40)


def fuera(sal):
    g, _ = empieza(1, plan=primero("fuera", range(4, 11)))
    graba(g, sal, "fuera", (0x639E,), 4, 40)


def arbol(sal):
    g, _ = empieza(1, plan=primero("arbol", range(13, 3, -1)))
    graba(g, sal, "arbol", (0x639E,), 3, 40)


def bunker(sal):
    g, _ = empieza(8, plan=primero("bunker", range(10, 1, -1), fuerzas=range(120, 20, -4)))
    graba(g, sal, "bunker", (0x640C,), 4, 20)


def atras(sal):
    def plan(g):
        m = g.mem
        if m[0xE071] != 1:
            return None
        v, b = g.vdp.vram, (m[0xE056], m[0xE057])
        for d in (39, 38, 37, 36, 40, 41):
            if not any(guion.vuela(v, b, d, 4, 120, (m[0xE08F], m[0xE062]), pc, True)[1] for pc in (91, 95, 100)):
                return d, 4, 120
        raise SystemExit("no hay golpe hacia atras")
    g, _ = empieza(2, plan=plan, efecto=6)
    graba(g, sal, "atras", (0x639E,), 3, 40)


def busca_putt(que):
    def plan(g):
        m = g.mem
        v, cu = g.vdp.vram, F.mapa_cuestas(F.hoyo(m[0xE081]))
        bola, centro = (m[0xE056], m[0xE057]), (m[0xE07C], m[0xE07D])
        if m[0xE071] > 2:
            return None
        for fuerza in range(20, 119):
            for d in range(1, 77):
                s = []
                camino, entra = guion.patea(v, cu, centro, bola, d, fuerza, s)
                if not entra and s and s[0] == que:
                    return d, fuerza
        raise SystemExit("no hay putt: " + que)
    return plan


def en_green(n, bola, plan):
    """Al green del hoyo n con un golpe dado y la bola puesta en `bola` (en el mapa del hoyo, desde el centro)."""
    g, j = empieza(n, plan_green=plan)
    h = F.hoyo(n)
    g.mem[0xE056], g.mem[0xE057] = h["green"][0] - 2 + bola[0], h["green"][1] + 4 + bola[1]
    g.mem[0xE071] = 1
    g.pc = 0x640C
    hasta(g, 0x6F5D)
    return g


def roza(sal):
    graba(en_green(1, (0, 9), busca_putt("roza")), sal, "roza", (0x71CD,), 3, 60)


def salta(sal):
    graba(en_green(1, (2, -5), busca_putt("salta")), sal, "salta", (0x71CD,), 3, 60)


def hoyo_en_uno(sal):
    g, _ = empieza(1)
    while g.mem[0xE081] != 4:
        hasta(g, 0x641E)
        g.paso()
        hasta(g, 0x633B)
    graba(g, sal, "hoyo_en_uno", (0x641E,), 4, 0)


def match(sal):
    def plan_green(g):
        """El 2, que esta mas lejos, se queda corto; al 1 se le pregunta si da por buena la bola del 2."""
        m = g.mem
        if m[0xE09F] & 0x30 or m[0xE09F] & 2 == 0:
            return None
        v, cu = g.vdp.vram, F.mapa_cuestas(F.hoyo(m[0xE081]))
        bola, centro = (m[0xE056], m[0xE057]), (m[0xE07C], m[0xE07D])
        for fuerza in range(10, 119):
            for d in range(1, 77):
                camino, entra = guion.patea(v, cu, centro, bola, d, fuerza)
                y, x = camino[-1]
                if not entra and 12 < abs(y + 4 - centro[0]) + abs(x - centro[1]) < 20:
                    return d, fuerza
        return None
    g, j = empieza(17, 3, plan_green=plan_green)
    j.contesta = "espacio"
    m, h = g.mem, F.hoyo(17)
    m[0xE056], m[0xE057] = h["green"][0] - 2, h["green"][1] + 14
    m[0xE09B], m[0xE09C] = h["green"][0] + 2, h["green"][1] - 4
    m[0xE071] = m[0xE09E] = 1
    m[0xE09F] = 0xC0
    m[0xE074] = 1                                       # el 1 gana por un hoyo, y quedan dos
    g.pc = 0x640C
    hasta(g, 0x6F5D)
    graba(g, sal, "match", (0x672C,), 4, 40)


def tarjeta(sal):
    g, _ = empieza(1)
    g.mem[0xE901:0xE901 + len(TARJETA)] = bytes(TARJETA)
    g.vdp.vram[0x3C31:0x3C34] = MARCADOR
    g.mem[0xE082] = 19
    g.sp -= 2
    g.pc = 0x7C80
    hasta(g, 0x7E9B)
    pulsa(g, [])
    graba(g, sal, "tarjeta", (0x7EBF,), 2, 90)


ESCENAS = {f.__name__: f for f in (titulo, dibujo_hoyo, partida, partida_18, agua, bota, fuera, arbol, bunker, atras,
                                   roza, salta, hoyo_en_uno, match, tarjeta)}

if __name__ == "__main__":
    for n in sys.argv[2:] or ESCENAS:
        ESCENAS[n](sys.argv[1])
