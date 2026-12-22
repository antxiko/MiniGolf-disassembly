#!/usr/bin/env python3
"""Los siete sonidos, leidos de la ROM (0x69F9): el juego manda los 14 registros al PSG de una vez (0x69CD) y no
vuelve a tocarlo; la envolvente lo apaga sola. Aqui van a tools/psg_sintesis.py tal cual. El del golpe cambia con el
palo (0x69ED), y va con el W1 y con el SW.

Uso: sonidos.py <carpeta_mp3>
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import formatos as F  # noqa: E402


def piezas():
    """{nombre: (registros, cuadros que suena)}."""
    out = {}
    for n, r in F.sonidos().items():
        r = bytearray(r)
        dura = 256 * (r[11] | r[12] << 8) / 1789772.5       # una rampa de la envolvente
        for nombre, palo in (("golpe_w1", 13), ("golpe_sw", 2)) if n == "golpe" else ((n, None),):
            if palo:
                r[6] = palo >> 1
            out[nombre] = (bytes(r), int(dura * 60) + 6)
    return out


def mp3s(carpeta):
    import psg_sintesis as ps
    os.makedirs(carpeta, exist_ok=True)
    for nombre, (regs, n) in piezas().items():
        cuadros = [[(k, v) for k, v in enumerate(regs)]] + [[]] * n
        ruta = os.path.join(carpeta, nombre + ".mp3")
        ps.a_mp3(ps.sintetiza(cuadros, 60, {7: 0xB8}), ruta)
        print(ruta, regs.hex(" "), "%.2f s" % (n / 60))


if __name__ == "__main__":
    mp3s(sys.argv[1] if len(sys.argv) > 1 else "docs/audio")
