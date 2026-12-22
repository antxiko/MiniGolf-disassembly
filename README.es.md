# Mini Golf - desensamblado comentado

*(Also [in English](README.md).)*

El desensamblado comentado de **Mini Golf** (Namcot, 1985) para MSX: un cartucho de 16 KB.

- **100 %** del binario explicado: 11.206 bytes de código y 5.178 de datos con nombre; ni un byte sin asignar.
- **47,9 %** de las instrucciones comentadas, 620 rutinas y etiquetas.
- El listado se reensambla en el volcado **byte a byte** (`make verify`).
- Todas las imágenes y sonidos salen de leer la ROM o de ejecutarla en un Z80 escrito en Python (`make imagenes`, `make gif`, `make musica`); el título, los 18 hoyos, los 18 greens y la tarjeta leídos de la ROM coinciden byte a byte con la VRAM del cartucho en marcha.
- Una bola que a veces bota en el agua, una opción escondida en la portada y un mensaje de ganador que no da tiempo a leer están en [SECRETOS Y FALLOS](docs/es/SECRETOS-Y-FALLOS.md).

La web: <https://antxiko.github.io/MiniGolf-disassembly/es/>
(en inglés: <https://antxiko.github.io/MiniGolf-disassembly/>).

## Rehacerlo

La imagen de la ROM no se distribuye. Pon la tuya en la raíz como `minigolf.rom` (sha1 `d2bf2769...`) y ejecuta `make`. Los detalles están en [POR DENTRO](docs/es/POR-DENTRO.md).

## Legal

El juego es de Namco (Bandai Namco) y de quien tenga sus derechos. La licencia de `LICENSE` cubre solo las herramientas, comentarios, análisis y documentación de aquí. Ver [AVISO-LEGAL.md](AVISO-LEGAL.md).
