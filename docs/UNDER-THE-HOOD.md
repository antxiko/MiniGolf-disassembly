# Under the hood

## Rebuilding the ROM

The cartridge image is not distributed. With yours in the root as `minigolf.rom` (16,384 bytes, sha1
`d2bf27695023a3e7daaeab1cb76572f2c412de1e`):

    make comprueba    # the sha256 of the dump
    make              # trace, listing, byte-for-byte reassembly and checks
    make test         # the tests
    make imagenes     # the pictures on this site (needs PIL)
    make gif          # the played GIFs (needs PIL)
    make musica       # the MP3s (needs lameenc)
    make web          # the pages, with Jekyll

`make verify` reassembles `src/minigolf.asm` with pasmo and compares it with the ROM: it has to come out identical byte for byte.
`make sanity` checks what reassembly cannot see: that no byte declared as data is being read as code, that no entry
point falls inside a data zone and that not one byte is left unassigned.

## The numbers

| | |
|---|---|
| bytes of code | 11,206 |
| bytes of data, named | 5,178 |
| bytes unidentified | 0 |
| instructions | 5,222 |
| commented instructions | 2,502 (47.9%) |
| routines and labels | 620 (none below 10% commented) |

They come from `make sanity` and `make densidad`, and `tests/test_web.py` checks that the front page and this one say the
same as the listing.

## A program without interrupts

There is no frame and there are no tasks: the program runs from top to bottom, and every wait is a counting loop (`espera`, 0x407E; each
turn, seven and a half milliseconds). The ball in flight, the power bar and the blinking player label are loops that draw, wait and
read the controls.

The VDP interrupt is off, except once: at the end of a game `espera_interrupcion` (0x674E) turns it on, waits for one and
turns it off. That way it goes back to the title with a clean stack, wherever it came from.

## The screen is the map

The game does not keep the terrain anywhere. It draws the hole in VRAM and then reads it: the colour of the dot under the ball says
whether it is fairway, rough, bunker, water or tree (`mira_suelo`, 0x5E49), and the chequers, whether it is out
(`mira_alrededor`, 0x6014). On the green the cup is simply whatever is black (`pisa_agujero`, 0x70CF).

That is why everything goes through five drawing routines: dots (`apaga_punto`, 0x467C), lines (`linea`, 0x46A5), curves (`curva`, 0x49D1), fill
(`rellena`, 0x6057) and 16x16 drawings (`pinta_dibujo`, 0x4500). The screen starts with every dot lit, and drawing means
turning them off.

The curves are parabolas: each stretch is worked out from first and second differences, multiplied by 1, 3, 5... 31, which
add up to the squares.

## A shot, step by step

`golpe` (0x57A4) prepares three lists before moving the ball, and then walks through them:

- the steps in columns (0xE600) and in rows (0xE700): one dot per step on the long axis, and on the other one following a
  different pattern for each of the 19 angles (0x5DDC);
- the height at each step (0xE800): the arc is a square root, done by hand (`raiz`, 0x5D3F).

When the wind, a tree or a slope changes the course, the first two lists are rebuilt and it carries on from where it was.

`tools/guion.py` does those same sums in Python. The path it works out and the one the ball follows in the cartridge match dot by
dot, except where the game rolls the dice along the way: spin out of the rough, coming out of a bunker, and bouncing off a tree or
the flag. In the 18-hole game on the scorecard, 47 of the 51 shots come out the same; of the other four, three are from the rough and one hits the flag.

## Randomness

Two 8-bit numbers (0xE000) that start at zero on power-up. Every reading of the controls uses one up
(`azar`, 0x47B1), so it depends on how long you took on each screen.

## The RAM

| address | what is there |
|---|---|
| 0xE000 | the random numbers; at 0xE002, the dot being read or drawn |
| 0xE055 | the club; 0xE056 and 0xE057, the row and column of the ball; 0xE059, its direction |
| 0xE06A | where the ball is; 0xE06B and 0xE06C, the cup |
| 0xE071 | strokes on this hole; 0xE074, the score; the other player's, at 0xE09D and 0xE09E |
| 0xE07F | where the hole data is being read |
| 0xE09F | the state: whose turn, who has reached the green, who has finished, and the mode |
| 0xE100 | the points of the outline |
| 0xE600 | the lists of steps and, at 0xE800, the list of heights |
| 0xE901 | the scorecard |
| 0xEA00 | the map of slopes on the green |
| 0xEE00 | the sprites |
| 0xF002 | the data of the hole, copied from the ROM |

## The tools

- `tools/z80trace.py` traces the flow from the entry points in `src/minigolf.entries`; `tools/mkasm.py`
  writes the listing with the notes in `src/minigolf.notes`.
- `tools/cartucho_run.py` runs the cartridge on a Z80 written in Python, with the VDP in `tools/vdp.py`. The timings of
  the BIOS routines are counted by hand: the pace of the GIFs is approximate.
- `tools/formatos.py` reads the ROM without running it and draws every screen with the game's own rules; `tests/test_formatos.py`
  compares it with the VRAM of the running cartridge.
- `tools/guion.py` works out the shots and `tools/escenas.py` records the GIFs; `tools/imagenes.py` and `tools/sonidos.py`
  make the pictures and the MP3s.
