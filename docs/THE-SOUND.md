# The sound

There is no music and no sound engine. Each sound is 14 bytes, PSG registers 0 to 13, sent in one go
(`suena`, 0x69CD). From then on the game does not touch the chip again: the envelope fades it out by itself.

There are seven (`sonidos`, 0x69F9). The one for the shot changes with the club: the noise period is half the club number (0x69ED), higher with the SW and
lower with the W1.

What follows comes from synthesising those registers as they are (`tools/sonidos.py`). It was not recorded from an MSX.

The shot with the W1 (`suena_golpe`, 0x6390):

<audio controls src="audio/golpe_w1.mp3"></audio>

The shot with the SW, the same sound with a higher noise:

<audio controls src="audio/golpe_sw.mp3"></audio>

Into the water (`al_agua`, 0x5A74):

<audio controls src="audio/agua.mp3"></audio>

The putter, and the ball against a tree or the flag (`rebota_suena`, 0x5EB9):

<audio controls src="audio/toque.mp3"></audio>

The ball in a bunker, skipping on the water or jumping over the cup (`salta_agujero`, 0x708A):

<audio controls src="audio/arena.mp3"></audio>

Holed (`bola_dentro`, 0x71AE):

<audio controls src="audio/dentro.mp3"></audio>

The button (`suena_boton`, 0x6A5B):

<audio controls src="audio/boton.mp3"></audio>

Changing club, direction or spin (`suena_cambio`, 0x6A61):

<audio controls src="audio/cambio.mp3"></audio>
