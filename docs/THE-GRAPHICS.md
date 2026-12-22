# The graphics

Everything comes from reading the ROM with `tools/formatos.py`. Click for the real size.

## The ball

[![The sprites](imagenes/sprites.png)](imagenes/sprites_1x1.png)

Height is told by size: the ball has seven drawings, one every six dots of height (0x54C6), and moves up the screen by those
same dots. Below it goes the shadow, which shrinks and is gone above 24 (0x55A6). In the bottom row, the two splashes and
the flag. With two players, player 1's ball is white and player 2's is red (`cambia_colores`, 0x6869).

## The arrow

[![The 76 arrows](imagenes/flechas.png)](imagenes/flechas_1x1.png)

The aiming arrow and the wind arrow are not in the ROM. The game traces them every time with the same line routine as the title,
in four characters that are not on screen, and copies the result to a sprite (`dibuja_flecha`, 0x6A93). These are all 76.

## The course

[![The drawings of the course](imagenes/dibujos.png)](imagenes/dibujos_1x1.png)

The tree, the pine, the green and the tee; the four bunkers and the four lakes. The third lake is a Pac-Man, and it shows up
only once, on hole 11.

They are laid over whatever is there dot by dot (`pinta_dibujo`, 0x4500). In SCREEN 2 each row of eight dots only
allows two colours, so the routine picks which of the previous two to keep.

## The letters

[![The characters used during play](imagenes/letras.png)](imagenes/letras_1x1.png)

The first 192 characters during play: the alphabet three times, in white, in red and in black on grey for the panel, and the
pieces of the frame and of the weathercock. The J slot holds a full stop and the Q slot an "m": no text in the game uses
those two letters.
