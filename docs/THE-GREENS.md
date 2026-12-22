# The greens

Once everybody's ball is on the green, the screen zooms in: eight dots for each one before. The outline is always the same
(0x6EB8); what changes from hole to hole is the slopes. Here are all 18, at their real size, drawn from the ROM
(`formatos.pantalla_green`) and checked against the cartridge's VRAM: 0 different bytes.

| | | |
|---|---|---|
| ![Green of hole 1](imagenes/green_01.png) | ![Green of hole 2](imagenes/green_02.png) | ![Green of hole 3](imagenes/green_03.png) |
| Hole 1 | Hole 2 | Hole 3 |
| ![Green of hole 4](imagenes/green_04.png) | ![Green of hole 5](imagenes/green_05.png) | ![Green of hole 6](imagenes/green_06.png) |
| Hole 4 | Hole 5 | Hole 6 |
| ![Green of hole 7](imagenes/green_07.png) | ![Green of hole 8](imagenes/green_08.png) | ![Green of hole 9](imagenes/green_09.png) |
| Hole 7 | Hole 8 | Hole 9 |
| ![Green of hole 10](imagenes/green_10.png) | ![Green of hole 11](imagenes/green_11.png) | ![Green of hole 12](imagenes/green_12.png) |
| Hole 10 | Hole 11 | Hole 12 |
| ![Green of hole 13](imagenes/green_13.png) | ![Green of hole 14](imagenes/green_14.png) | ![Green of hole 15](imagenes/green_15.png) |
| Hole 13 | Hole 14 | Hole 15 |
| ![Green of hole 16](imagenes/green_16.png) | ![Green of hole 17](imagenes/green_17.png) | ![Green of hole 18](imagenes/green_18.png) |
| Hole 16 | Hole 17 | Hole 18 |

The 1st has no slopes; the others, between five and ten.

## The slopes

[![The four slopes](imagenes/cuestas.png)](imagenes/cuestas_1x1.png)

Each slope is two bytes: which way it falls and where it goes. It covers 20 eight-by-eight cells in four rows of four, six, six and four
(`pinta_cuestas`, 0x7569). The game has no physics for them: every 12 steps on a slope it calls the wind routine, with the
slope as a wind blowing downhill, and the ball turns (`pisa_cuesta`, 0x7642).

The ball slows down: every eight steps it waits a little longer between one and the next (0x7043). That wait stands in for the wind
speed, so the slower the ball goes, the more the slope bends it. A firm putt is affected much less.

## The cup

To go in, the ball has to stop on it, and every step over the cup costs it two (0x7009). If it arrives with pace and
crosses it, it comes out turned nine directions, 43 degrees (`roza_agujero`, 0x7693). And if it has 15 steps or more left, it
also **jumps** over it (`salta_agujero`, 0x708A), only once per shot.

![It jumps over](imagenes/salta.gif)
![It lips out](imagenes/roza.gif)

Both putts were found with `guion.patea`, and the ball was put in place from RAM.

There is no chance on the green: same ball, same direction and same power, same putt every time. The only thing drawn at random, on
arrival, is up to seven extra dots to the right in the position of the ball (`amplia_bola`, 0x45E7).
