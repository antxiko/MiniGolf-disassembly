"""Lo que se afirma del cartucho, comprobado contra sus bytes y su listado.

Con la ROM delante se lee ella; sin ella (un clon del repositorio), el binario que sale de reensamblar
el listado (`make verify` lo deja en work/minigolf.bin, igual que la ROM byte a byte).
"""

import os
import re
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import formatos as F  # noqa: E402
import guion  # noqa: E402

ASM = os.path.join(RAIZ, "src", "minigolf.asm")
_D = {}
m = F.ROM.m


def lineas():
    if "asm" not in _D:
        with open(ASM, encoding="utf-8") as f:
            _D["asm"] = f.read().splitlines()
    return _D["asm"]


def instrucciones():
    if "ins" not in _D:
        out = {}
        for ln in lineas():
            g = re.match(r"^\t(\S.*?)\s*;([0-9a-f]{4})", ln)
            if g and not g.group(1).startswith("def"):
                out[int(g.group(2), 16)] = re.sub(r"\s+", " ", g.group(1)).strip()
        _D["ins"] = out
    return _D["ins"]


def quien_toca(texto):
    return sorted(a for a, i in instrucciones().items() if texto in i)


class Cartucho(unittest.TestCase):
    def test_cabecera(self):
        self.assertEqual(m(0x4000, 4), bytes([0x41, 0x42, 0x11, 0x40]))
        self.assertEqual(len(F.ROM.b), 0x4000)

    def test_registros_del_vdp(self):
        r = m(0x4076, 8)
        self.assertEqual(r, bytes([0x02, 0x82, 0x0F, 0x7F, 0x07, 0x7E, 0x03, 0x00]))
        self.assertEqual((r[2] * 0x400, (r[4] & 4) * 0x800, r[5] * 0x80, r[6] * 0x800), (0x3C00, 0x2000, 0x3F00, 0x1800))
        self.assertFalse(r[1] & 0x20)                                  # sin interrupcion

    def test_la_interrupcion_solo_se_enciende_en_un_sitio(self):
        ins = instrucciones()
        self.assertEqual(quien_toca("0e201h"), [0x675D])               # B = 0xE2 al registro 1
        self.assertEqual([a for a, i in ins.items() if i == "ei"], [0x6763])
        self.assertEqual(quien_toca("jp (hl)"), [])

    def test_lo_que_no_se_usa(self):
        for a in ("enciende_punto", "pinta_hexadecimal"):
            self.assertEqual(quien_toca(a), [], a)
        self.assertEqual(set(m(0x7FF4, 12)), {0xFF})
        self.assertEqual((m(0x4010)[0], m(0x7C4D)[0], m(0x48E1, 4)), (0x0C, 0xFC, bytes([0, 6, 0x21, 0])))
        for v in ("(0e060h)", "(0e061h)", "(0e078h)", "(0e083h)"):
            self.assertEqual([instrucciones()[a] for a in quien_toca(v)], ["ld %s,a" % v], v)


class Hoyos(unittest.TestCase):
    def test_metros_y_par(self):
        h = [F.hoyo(n) for n in range(1, 19)]
        self.assertEqual((sum(x["metros"] for x in h), sum(x["par"] for x in h)), (5721, 72))
        d = F.direcciones()
        self.assertEqual((min(g - a for a, g in d), max(g - a for a, g in d)), (40, 81))
        self.assertEqual([len(x["cuestas"]) for x in h][0], 0)
        self.assertEqual({len(x["cuestas"]) for x in h[1:]}, {5, 6, 7, 8, 10})

    def test_el_lago_pacman_solo_en_el_11(self):
        self.assertEqual([n for n in range(1, 19) for t in F.hoyo(n)["lagos"] if t[0] == 3], [11])

    def test_los_metros_de_la_pagina(self):
        for f in ("docs/es/LOS-HOYOS.md", "docs/THE-HOLES.md"):
            with open(os.path.join(RAIZ, f), encoding="utf-8") as g:
                t = g.read()
            for n in range(1, 19):
                self.assertIn("| %d: par %d, %d m |" % (n, F.hoyo(n)["par"], F.hoyo(n)["metros"]), t, n)


class Golpe(unittest.TestCase):
    def test_palos(self):
        self.assertEqual([F.nombre_palo(k) for k in range(1, 14)],
                         ["PT", "SW", "PW", "I9", "I8", "I7", "I6", "I5", "I4", "I3", "W5", "W3", "W1"])
        self.assertEqual([F.alcance(k) for k in range(1, 14)], [14, 29, 27, 45, 50, 55, 59, 64, 68, 73, 86, 95, 105])
        self.assertEqual([max(F.alturas(F.pasos_golpe(k, 120, 1), k)) for k in range(1, 14)],
                         [0, 40, 8, 40, 40, 39, 38, 39, 37, 37, 37, 36, 35])

    def test_la_tabla_de_palos_de_la_web(self):
        for f in ("docs/es/LA-PARTIDA.md", "docs/THE-GAME.md"):
            with open(os.path.join(RAIZ, f), encoding="utf-8") as g:
                t = g.read()
            for k in range(1, 14):
                self.assertRegex(t, r"\| %s[^|]*\| %d \| %d \|" % (F.nombre_palo(k), F.alcance(k),
                                 max(F.alturas(F.pasos_golpe(k, 120, 1), k))))

    def test_el_agua_bota(self):
        ins = instrucciones()
        self.assertEqual([ins[a] for a in (0x5A36, 0x5A3F, 0x5A6F)], ["cp 074h", "cp 03ch", "cp 00dh"])
        self.assertEqual(0xB8 - 0x40, 120)                              # la barra: de la fila 64 a la 184

    def test_el_viento_gira_entre_1_y_7(self):
        g = {min(abs(guion.gira_viento(38, v, s) - 38), 76 - abs(guion.gira_viento(38, v, s) - 38))
             for v in range(1, 77) for s in range(10)}
        self.assertEqual(g, {1, 2, 3, 4, 5, 6, 7})
        self.assertEqual(guion.gira_viento(38, 38, 0), 39)              # a favor y a cero tambien

    def test_da_la_vuelta_con_75(self):
        ins = instrucciones()
        self.assertEqual([ins[a] for a in (0x5F82, 0x5F8C, 0x76E5)], ["sub 04bh", "add a,04bh", "sub 04bh"])
        self.assertEqual([ins[a] for a in (0x579B, 0x5AFC, 0x6C15)], ["sub 04ch"] * 3)

    def test_los_efectos(self):
        ins = instrucciones()
        self.assertEqual([ins[a] for a in (0x6D34, 0x6D39, 0x6DDA)], ["ld (hl),006h", "cp 00bh", "cp 00bh"])

    def test_la_division_falla_con_255(self):
        mal = [(d, c) for d in range(1, 121) for c in range(1, 20)
               if F.divide(d * F.coseno(c), 255)[0] != d * F.coseno(c) // 255]
        self.assertEqual(len(mal), 594)                                 # de 2.280: una cuarta parte
        self.assertTrue(all(F.divide(d * F.coseno(c), 255)[0] == d * F.coseno(c) // 255 - 1 for d, c in mal))
        self.assertTrue(all(F.divide(x, a)[0] == x // a for a in range(1, 128) for x in range(0, 65536, 257)))

    def test_hoyos_6_y_11(self):
        ins = instrucciones()
        self.assertEqual([ins[a] for a in (0x69AA, 0x69AE, 0x69B6)], ["cp 006h", "cp 00bh", "ld a,01dh"])
        self.assertEqual(F.parte(0x1D), (2, 10))                        # arriba a la derecha, en diagonal

    def test_golpes_permitidos_y_mejor(self):
        ins = instrucciones()
        self.assertEqual((ins[0x6264], ins[0x405D]), ("add a,007h", "ld a,048h"))

    def test_el_borde_izquierdo_no_para(self):
        ins = instrucciones()
        self.assertEqual([ins[a] for a in (0x7072, 0x7073)], ["inc (hl)", "cp 0deh"])     # sin salto detras
        self.assertTrue(all(ins[a].startswith("jr putt_borde_para") for a in (0x7078, 0x7081)))


class Sonido(unittest.TestCase):
    def test_siete_sonidos(self):
        s = F.sonidos()
        self.assertEqual(len(s), 7)
        self.assertEqual(0x69F9 + 7 * 14, 0x6A5B)
        self.assertTrue(all(r[8] & r[9] & r[10] & 0x10 for r in s.values()))              # todos con envolvente

    def test_solo_se_escribe_el_psg_en_cuatro_sitios(self):
        self.assertEqual(len(quien_toca("call 00093h")), 4)


class Textos(unittest.TestCase):
    def test_textos_y_traducciones(self):
        t = {a: s for a, s, _ in F.textos()}
        self.assertEqual(t[0x66D7], "CONGRATULATIONS")
        self.assertEqual(t[0x5EFE], "PENALTY +1")
        tr = F.traducciones()
        self.assertEqual(set(t), set(tr))
        for a, s in t.items():
            self.assertEqual(tr[a][0], s, hex(a))
        for a, s in t.items():
            self.assertFalse(set("JQ") & set(s), s)


class Listado(unittest.TestCase):
    def test_comentado_al_menos_al_45(self):
        n = c = 0
        for ln in lineas():
            g = re.match(r"^\t(\S+).*;([0-9a-f]{4})(.*)$", ln)
            if g and not g.group(1).startswith("def"):
                n += 1
                c += ";" in g.group(3)
        self.assertGreaterEqual(c / n, 0.45)

    def test_ningun_call_sin_nombre(self):
        self.assertEqual([i for i in instrucciones().values() if re.match(r"call .*L_[0-9A-F]{4}", i)], [])


if __name__ == "__main__":
    unittest.main()
