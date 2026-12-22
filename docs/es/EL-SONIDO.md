# El sonido

No hay música ni motor de sonido. Cada sonido son 14 bytes, los registros 0 a 13 del PSG, que se mandan de una vez
(`suena`, 0x69CD). A partir de ahí el juego no vuelve a tocar el chip: la envolvente lo apaga sola.

Son siete (`sonidos`, 0x69F9). El del golpe cambia con el palo: el periodo del ruido es la mitad del número del palo (0x69ED), más agudo con el SW y más
grave con el W1.

Lo que sigue sale de sintetizar esos registros tal cual (`tools/sonidos.py`). No está grabado de un MSX.

El golpe con el W1 (`suena_golpe`, 0x6390):

<audio controls src="../audio/golpe_w1.mp3"></audio>

El golpe con el SW, el mismo sonido con el ruido más agudo:

<audio controls src="../audio/golpe_sw.mp3"></audio>

Al agua (`al_agua`, 0x5A74):

<audio controls src="../audio/agua.mp3"></audio>

El toque del putter, y la bola contra un árbol o la bandera (`rebota_suena`, 0x5EB9):

<audio controls src="../audio/toque.mp3"></audio>

La bola en un búnker, botando en el agua o saltando por encima del agujero (`salta_agujero`, 0x708A):

<audio controls src="../audio/arena.mp3"></audio>

Dentro (`bola_dentro`, 0x71AE):

<audio controls src="../audio/dentro.mp3"></audio>

El botón (`suena_boton`, 0x6A5B):

<audio controls src="../audio/boton.mp3"></audio>

Cambiar de palo, de dirección o de efecto (`suena_cambio`, 0x6A61):

<audio controls src="../audio/cambio.mp3"></audio>
