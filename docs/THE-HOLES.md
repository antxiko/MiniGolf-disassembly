# The holes

The 18 holes, at their real size, drawn from the ROM with the same rules as the game (`formatos.pantalla_hoyo`) and checked
against the cartridge's VRAM: 0 different bytes in all 18. The cup lands somewhere different every time, within a 7 by 10
dot box (0x62C3); here it sits in the middle, with no wind.

| | | |
|---|---|---|
| ![Hole 1](imagenes/hoyo_01.png) | ![Hole 2](imagenes/hoyo_02.png) | ![Hole 3](imagenes/hoyo_03.png) |
| 1: par 4, 341 m | 2: par 4, 322 m | 3: par 5, 503 m |
| ![Hole 4](imagenes/hoyo_04.png) | ![Hole 5](imagenes/hoyo_05.png) | ![Hole 6](imagenes/hoyo_06.png) |
| 4: par 3, 161 m | 5: par 4, 288 m | 6: par 4, 311 m |
| ![Hole 7](imagenes/hoyo_07.png) | ![Hole 8](imagenes/hoyo_08.png) | ![Hole 9](imagenes/hoyo_09.png) |
| 7: par 5, 487 m | 8: par 3, 151 m | 9: par 4, 292 m |
| ![Hole 10](imagenes/hoyo_10.png) | ![Hole 11](imagenes/hoyo_11.png) | ![Hole 12](imagenes/hoyo_12.png) |
| 10: par 4, 242 m | 11: par 5, 559 m | 12: par 4, 295 m |
| ![Hole 13](imagenes/hoyo_13.png) | ![Hole 14](imagenes/hoyo_14.png) | ![Hole 15](imagenes/hoyo_15.png) |
| 13: par 4, 353 m | 14: par 3, 158 m | 15: par 4, 300 m |
| ![Hole 16](imagenes/hoyo_16.png) | ![Hole 17](imagenes/hoyo_17.png) | ![Hole 18](imagenes/hoyo_18.png) |
| 16: par 4, 338 m | 17: par 3, 175 m | 18: par 5, 445 m |

5,721 metres and par 72 in all. The area outside the course is yellow and black on the front nine and yellow and light blue on the
back nine (`color_fuera`, 0x4E0F).

## How one is drawn

![Hole 1 being drawn](imagenes/dibujo_hoyo.gif)

A hole takes between 40 and 81 bytes (`hoyo_1`, 0x7717). It is not a map but a list:

- the par and the three digits of the metres;
- the points of the fairway outline, which the game joins with curves (`curva`, 0x49D1): each stretch goes from the midpoint of
  one side to the midpoint of the next, in 16 straight lines;
- where to fill from, the tee and the green;
- the bunkers and the lakes, each with its type, out of four, and its place;
- a pine and the other trees.

The edge of the rough is not in the ROM: the game looks, column by column, for where the drawing starts and ends, sets
points about twelve away and joins them with another curve (`pinta_fuera`, 0x4B43). Whatever lies beyond is chequered,
and the chequers are the rule: the ball is out of bounds if the eight dots around it are lit one on, one off
(`mira_alrededor`, 0x6014).

The metres on the panel are just a number, not a measure of the drawing: on hole 10 there are 120 screen dots from tee to green
for 242 metres; on hole 1, 123 dots for 341.
