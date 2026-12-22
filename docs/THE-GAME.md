# The game

[![The title](imagenes/titulo.png)](imagenes/titulo_1x1.png)
![The title being drawn](imagenes/titulo.gif)

The title is not stored as a picture: the cartridge traces the letters with lines, dot by dot and in plain view, and
flood-fills the four of MINI (`pinta_titulo`, 0x47CD).

[![The menu](imagenes/menu.png)](imagenes/menu_1x1.png)

There are three modes: one player, two players by strokes (fewest in total wins) and two players by holes, or match play
(most holes won). The marker in the menu is a Pac-Man (0x4E76).

You play with the cursor keys and SPACE or Z; X is the second button, the one that goes back. Joysticks work too, and with
two players each one uses their own (`lee_mandos`, 0x5692).

## One hole

![Hole 1, complete](imagenes/partida.gif)

Hole 1 in three strokes, one under par, with nothing touched: the cartridge runs on our Z80 and `tools/guion.py`
works out every shot from the rules in the listing. This is the 18th, a par 5. In this GIF and in
several of those below, the hole is reached directly, by changing the pointer to its data in RAM:

![Hole 18, complete](imagenes/partida_18.gif)

Each shot is three choices:

1. **The club** (`pide_palo`, 0x6775). The game suggests one from the distance to the hole (0x69BC); in a bunker, always the SW.
2. **The direction** (`pide_direccion`, 0x6B74), out of 76. Left and right move it one at a time; up and down, a quarter
   turn. The arrow starts out pointing at the hole, but only in eight bearings. On holes 6 and 11, which bend, the first
   shot points up and to the right (0x69B6).
3. **The power** (`pide_fuerza`, 0x6CE8): a bar that goes up and down by itself, from 0 to 120. While it moves you choose the spin.

## The clubs

[![The flight of each club](imagenes/vuelos.png)](imagenes/vuelos_1x1.png)

The height of the ball at each step at full power: white is in the air, yellow is rolling. The ball climbs in a straight line
for a third of the shot, falls in an arc for another third, bounces up to twice and rolls (`alturas`, 0x5D60).

| Club | Range, in screen dots | Highest point |
|---|---|---|
| PT (putter) | 14 | 0 |
| SW | 29 | 40 |
| PW | 27 | 8 |
| I9 (9 iron) | 45 | 40 |
| I8 | 50 | 40 |
| I7 | 55 | 39 |
| I6 | 59 | 38 |
| I5 | 64 | 39 |
| I4 | 68 | 37 |
| I3 | 73 | 37 |
| W5 (5 wood) | 86 | 37 |
| W3 | 95 | 36 |
| W1 | 105 | 35 |

The range is multiplied by the power, and then by a random percentage, 91 to 100 (`golpe_azar`, 0x5862). It never comes
out the same twice, and never beats the table. The PW is the low running shot: neither wind nor spin moves it.

## Wind and spin

The weathercock shows where the wind blows to, with its speed underneath, 0.0 to 9.9 metres. It changes on every hole. The wind does
not push all the way: it turns the ball just once, exactly halfway through the shot (`viento`, 0x5F20), by 1 to 7
of the 76 directions. A side wind pushes more than a head wind. Only the units count: the decimals are shown and do nothing.

[![The spins](imagenes/efectos.png)](imagenes/efectos_1x1.png)

The spin is added at that same moment (`efecto`, 0x5FA6): 1 to 3 directions for the gentle ones and 4 to 6 for the strong
ones, at random. The last one, the arrow pointing down, cannot be chosen with the woods: the ball does not
turn and, with the SW and the irons, undoes backwards part of what it was going to roll.

![Backspin](imagenes/atras.gif)

## Where it lands

The game keeps no map of the terrain: it looks at the colour of the dot under the ball (`mira_suelo`, 0x5E49).

- **Rough** (yellow). The spin you chose is ignored: chance picks it (0x57BD), and with a wood it can be
  one of the strong ones.
- **Bunker** (grey). The ball stays where it lands. On the way out the direction wobbles; with the SW or the PW that is all, but
  any other club loses a quarter of the shot, and sometimes half of what is left: with the W1, one time in ten, or one in five
  if the edge is seven steps away or less (`golpe_fallo`, 0x5855).
- **Trees.** The trunk stops the ball at any height, and it flies off any way. The crown only does so between heights 5 and 15:
  higher goes over, and lower goes underneath, out of sight (`paso_arboles`, 0x59DE).
- **Water.** One more stroke. The game tries 38 directions and takes the ball out by the nearest bank
  (`saca_del_agua`, 0x5ABE).
- **Out of bounds** (the chequered area). One more stroke and the ball goes back to where it was (`fuera_de_limites`, 0x5B5F).
- **The flag.** If the ball passes exactly over the hole less than eight high, it hits the stick and bounces off (0x596B).

![A bunker](imagenes/bunker.gif)
![A tree](imagenes/arbol.gif)
![Into the water](imagenes/agua.gif)
![Out of bounds](imagenes/fuera.gif)

If the ball stops exactly in the hole without going through the green, it is a CHIP IN; if that was also the first stroke, a HOLE IN ONE.

![A hole in one](imagenes/hoyo_en_uno.gif)

This hole in one, on the 4th, was not staged either: it came up in the 18-hole game the script played.

## The score

One player, or two by strokes, see their score against par: ALBATROSS at three under, EAGLE, BIRDIE, PAR, BOGEY, DOUBLE BOGEY,
TRIPLE BOGEY and, from four over, FIGHT (`mensaje_resultado`, 0x72D9). You cannot take more than seven strokes over par:
at that point OVER TIMES comes up and those are written down (0x73A6).

![The scorecard](imagenes/tarjeta.gif)
[![The scorecard](imagenes/tarjeta.png)](imagenes/tarjeta_1x1.png)

The scorecard comes up after hole 9 and after hole 18, except in match play. This is the one from a whole game played by the script:
51 strokes, 21 under par. In the GIF the strokes were put in RAM (0xE901), and the scoreboard in VRAM, so as not to repeat the game. The best score starts at 72,
the par of the course, and is lost when you switch off.

## With two players

Whoever is farther from the hole plays; at the same distance, whoever won the last hole (`quien_tira`, 0x6E07). In match
play you can concede your opponent's ball: with both on the green, if it is less than 40 dots away; with one already in, if the other can only tie the hole. The game asks HIS BALL IS OK ?, a button is
yes and a direction is no (`da_por_buena`, 0x70F8). The match ends as soon as the lead cannot be caught
(`mira_ventaja`, 0x670D).

![Match play](imagenes/match.gif)

Here both balls were put on the green of hole 17 from RAM, with player 1 one hole up. Player 2 leaves it short, player 1 concedes the ball and holes their own.

If they end level, holes 16, 17 and 18 are played again until someone wins one (`mira_desempate`, 0x6456). The play-off is scored as
match play, even if the game was by strokes.
