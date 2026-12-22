"""tools/formatos.py y tools/guion.py leen la ROM sin ejecutarla; aqui se cotejan con el cartucho en marcha
(tools/cartucho_run.py), byte a byte de la VRAM y punto a punto del vuelo.
Va aparte del gate (tarda unos minutos): python3 -m unittest tests.test_formatos"""

import copy
import os
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import formatos as F  # noqa: E402
import guion  # noqa: E402
from cartucho_run import Cartucho, pulsa  # noqa: E402

_G = {}


def hasta(g, *pcs):
    while g.pc not in pcs:
        g.paso()


def en_titulo():
    if "titulo" not in _G:
        g = Cartucho()
        g.arranca()
        hasta(g, 0x416D)
        _G["titulo"] = g
    return copy.deepcopy(_G["titulo"])


def en_menu(tecla="espacio"):
    g = en_titulo()
    pulsa(g, [tecla])
    hasta(g, 0x418C, 0x418F)                                                 # suelta, o SELECT
    pulsa(g, [])
    hasta(g, 0x4218)
    return g


def en_partida(opcion=1, tecla="espacio"):
    """Hasta el principio del primer hoyo (0x623F)."""
    if (opcion, tecla) not in _G:
        g = en_menu(tecla)
        for _ in range(opcion - 1):
            pulsa(g, ["abajo"])
            hasta(g, 0x4232)
            pulsa(g, [])
            hasta(g, 0x4218)
        pulsa(g, ["espacio"])
        hasta(g, 0x4249)
        pulsa(g, [])
        hasta(g, 0x623F)
        _G[opcion, tecla] = g
    return copy.deepcopy(_G[opcion, tecla])


def en_hoyo(n, opcion=1):
    g = en_partida(opcion)
    d = F.direcciones()[n - 1][0]
    g.mem[0xE07F], g.mem[0xE080] = d & 255, d >> 8
    g.mem[0xE081] = g.mem[0xE082] = n
    hasta(g, 0x633B)
    return g


def azar_de(g, h):
    """Lo que ha sorteado el juego, leido de la RAM."""
    m = g.mem
    return F.Azar(m[0xE06C] - h["green"][1] - 4, m[0xE06B] - h["green"][0] + 1, m[0xE08F],
                  m[0xE062] * 10 + g.vdp.vram[0x3CBD])


class Pantallas(unittest.TestCase):
    def igual(self, a, b, que, menos=()):
        d = [hex(i) for i in range(0x4000) if a[i] != b[i] and not any(x <= i < y for x, y in menos)]
        self.assertEqual(d, [], que)

    def test_titulo_menu_y_letras(self):
        self.igual(en_titulo().vdp.vram, F.pantalla_titulo().v, "titulo")
        self.igual(en_menu().vdp.vram, F.pantalla_menu(1).v, "menu")
        self.igual(en_partida().vdp.vram, F.carga_partida(1).v, "letras")

    def test_los_18_hoyos_y_sus_greens(self):
        for n in range(1, 19):
            h, g = F.hoyo(n), en_hoyo(n)
            az = azar_de(g, h)
            self.igual(g.vdp.vram, F.pantalla_hoyo(n, az).v, "hoyo %d" % n)
            g.mem[0xE056], g.mem[0xE057] = h["green"][0] - 2, h["green"][1] + 4
            g.pc = 0x640C
            hasta(g, 0x6F5D)
            bola = g.mem[0xE056], g.mem[0xE057]
            self.igual(g.vdp.vram, F.pantalla_green(n, az, bola).v, "green %d" % n)
            mapa = {(f, c): g.mem[0xEA00 + 32 * f + c] for f in range(24) for c in range(32)
                    if g.mem[0xEA00 + 32 * f + c]}
            self.assertEqual(mapa, F.mapa_cuestas(h), n)

    def test_tarjeta(self):
        uno = [3, 3, 3, 1, 3, 3, 3, 2, 2, 4, 5, 4, 4, 3, 4, 4, 11, 5]
        dos = [4, 4, 10, 3, 4, 5, 5, 3, 4, 4, 5, 4, 4, 3, 4, 4, 3, 5]
        for a, b, hoyo in ((uno, None, 18), (uno, dos, 18), (uno, uno, 18), (uno[:9], dos[:9], 9)):
            g = en_partida()
            g.mem[0xE901:0xE901 + len(a)] = bytes(a)
            if b:
                g.mem[0xE913:0xE913 + len(b)] = bytes(b)
            g.mem[0xE082] = hoyo + 1
            g.sp -= 2
            g.pc = 0x7C80
            hasta(g, 0x7EBB)
            self.igual(g.vdp.vram, F.pantalla_tarjeta(a, b, hoyo, filas=6).v, "tarjeta",
                       [(0x1800, 0x1A80), (0x3F00, 0x3F80)])


class Juego(unittest.TestCase):
    def test_un_hoyo_jugado_como_se_calcula(self):
        """El guion juega el hoyo 1: cada vuelo y cada putt, punto a punto como los calcula."""
        g = en_partida()
        j = guion.Jugador(g)
        base, m = j.vigila, g.mem
        real, vistos, d = [], [], {}

        def sin_repetir(c):
            return [c[0]] + [b for a, b in zip(c, c[1:]) if a != b]

        def vigila(pc):
            base(pc)
            if pc == 0x57A4:
                real.clear()
                d["v"], d["b"] = bytes(g.vdp.vram), j.bola()
            elif pc == 0x586C:
                d["pc"] = g.a                          # el tanto por ciento que ha salido
            elif pc == 0x594D or pc == 0x6FEB:
                real.append(j.bola())
            elif pc == 0x639E:
                gp = j.golpes[-1]
                c, _ = guion.vuela(d["v"], d["b"], *gp[4:7], (m[0xE08F], m[0xE062]), d["pc"])
                vistos.append(sin_repetir([p[:2] for p in c]) == sin_repetir(real))
            elif pc == 0x6F8B:
                real.clear()
                d["v"], d["b"], d["c"] = bytes(g.vdp.vram), j.bola(), (m[0xE07C], m[0xE07D])
            elif pc in (0x705F, 0x7086):
                gp = j.golpes[-1]
                c, entra = guion.patea(d["v"], F.mapa_cuestas(F.hoyo(1)), d["c"], d["b"], gp[4], gp[6])
                vistos.append(c == real and entra)
        g.vigila = vigila
        hasta(g, 0x641E)
        self.assertEqual(vistos, [True] * 3)
        self.assertEqual(m[0xE901], 3)

    def test_select_guarda_el_ultimo_palo(self):
        for tecla, palo in (("select", 7), ("espacio", 13)):
            g = en_partida(1, tecla)
            hasta(g, 0x6358)
            g.mem[0xE0B4] = 7
            hasta(g, 0x635B)
            self.assertEqual(g.mem[0xE055], palo, tecla)

    def test_winner_no_se_llega_a_leer(self):
        g = en_partida(2)
        g.mem[0xE09F], g.mem[0xE082], g.mem[0xE074], g.mem[0xE09D] = 0x40, 19, 2, 1        # gana el 2
        g.pc = 0x643C
        hasta(g, 0x64A6)
        self.assertEqual("".join(F.letra_de(c) for c in g.vdp.vram[0x3CAA:0x3CBB]), "WINNER IS PLAYER1")
        g.ciclos, visto, n = 0, [], 0
        g.vigila = lambda pc: visto.append(pc) if pc == 0x6450 else None
        while not visto:
            g.un_cuadro()
            n += 1
        self.assertLessEqual(n, 2)

    def test_demasiados_golpes(self):
        g = en_hoyo(1)
        g.mem[0xE071] = 11                                                   # par 4: se permiten 11
        hasta(g, 0x7508)
        hasta(g, 0x71E1)
        g.paso()
        self.assertEqual(g.mem[0xE901], 11)

    def test_el_desempate_vuelve_al_16(self):
        g = en_partida(2)
        g.mem[0xE09F], g.mem[0xE082], g.mem[0xE074], g.mem[0xE09D] = 0x40, 19, 1, 1
        fin = F.direcciones()[17][1] + 2 * len(F.hoyo(18)["cuestas"]) + 2
        g.mem[0xE07F], g.mem[0xE080] = fin & 255, fin >> 8
        g.pc = 0x643F
        hasta(g, 0x6442)
        self.assertEqual(g.mem[0xE07F] | g.mem[0xE080] << 8, F.direcciones()[15][0])
        self.assertEqual((g.mem[0xE081], g.mem[0xE082], g.mem[0xE0A1]), (16, 16, 0xC0))


if __name__ == "__main__":
    unittest.main()
