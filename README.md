# Mini Golf - commented disassembly

*(También [en español](README.es.md).)*

The commented disassembly of **Mini Golf** (Namcot, 1985) for the MSX: a 16 KB cartridge.

- **100 %** of the binary explained: 11,206 bytes of code and 5,178 of named data; not one byte unassigned.
- **47.9 %** of the instructions commented, 620 routines and labels.
- The listing reassembles into the dump **byte for byte** (`make verify`).
- Every picture and sound comes from reading the ROM or running it on a Z80 written in Python (`make imagenes`, `make gif`, `make musica`); the title, the 18 holes, the 18 greens and the scorecard read from the ROM match the VRAM of the running cartridge byte for byte.
- A ball that sometimes skips on water, an option hidden on the title screen and a winner message nobody has time to read are in [SECRETS AND BUGS](docs/SECRETS-AND-BUGS.md).

The site: <https://antxiko.github.io/MiniGolf-disassembly/>
(in Spanish: <https://antxiko.github.io/MiniGolf-disassembly/es/>).

## Rebuilding it

The ROM image is not distributed. Put yours in the root as `minigolf.rom` (sha1 `d2bf2769...`) and run `make`. The details are in [UNDER THE HOOD](docs/UNDER-THE-HOOD.md).

## Legal

The game belongs to Namco (Bandai Namco) and its rights holders. The licence in `LICENSE` covers only the tools, comments, analysis and documentation here. See [LEGAL-NOTICE.md](LEGAL-NOTICE.md).
