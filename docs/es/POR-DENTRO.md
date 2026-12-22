# Por dentro

## Rehacer la ROM

La imagen del cartucho no se distribuye. Con la tuya en la raíz como `minigolf.rom` (16.384 bytes, sha1
`d2bf27695023a3e7daaeab1cb76572f2c412de1e`):

    make comprueba    # el sha256 del volcado
    make              # trazado, listado, reensamblado byte a byte y comprobaciones
    make test         # los tests
    make imagenes     # las imágenes de la web (necesita PIL)
    make gif          # las GIF jugadas (necesita PIL)
    make musica       # los MP3 (necesita lameenc)
    make web          # las páginas, con Jekyll

`make verify` reensambla `src/minigolf.asm` con pasmo y lo compara con la ROM: tiene que salir igual byte a byte.
`make sanity` comprueba lo que el reensamblado no ve: que ningún byte declarado como datos se esté leyendo como
código, que ningún punto de entrada caiga en una zona de datos y que no quede ni un byte sin asignar.

## Las cifras

| | |
|---|---|
| bytes de código | 11.206 |
| bytes de datos, con nombre | 5.178 |
| bytes sin identificar | 0 |
| instrucciones | 5.222 |
| instrucciones comentadas | 2.502 (47,9 %) |
| rutinas y etiquetas | 620 (ninguna por debajo del 10 % comentado) |

Las dan `make sanity` y `make densidad`, y `tests/test_web.py` comprueba que la portada y esta página dicen lo mismo
que el listado.

## Un programa sin interrupciones

No hay cuadro ni tareas: el programa va de arriba abajo, y cada espera es un bucle que cuenta (`espera`, 0x407E; cada vuelta, 7
milésimas y media). La bola que vuela, la barra de la fuerza y el parpadeo del rótulo del jugador son bucles que pintan, esperan y
leen los mandos.

La interrupción del VDP está apagada, menos una vez: al acabar la partida, `espera_interrupcion` (0x674E) la enciende, espera
una y la apaga. Así vuelve a la portada con la pila limpia, venga de donde venga.

## La pantalla es el mapa

El juego no guarda el terreno en ningún sitio. Dibuja el hoyo en la VRAM y luego la lee: el color del punto bajo la bola dice
si es calle, rough, búnker, agua o árbol (`mira_suelo`, 0x5E49), y los cuadritos, si está fuera (`mira_alrededor`, 0x6014).
En el green el agujero es, sencillamente, lo que está en negro (`pisa_agujero`, 0x70CF).

Por eso todo pasa por cinco rutinas de dibujo: puntos (`apaga_punto`, 0x467C), líneas (`linea`, 0x46A5), curvas (`curva`, 0x49D1), relleno
(`rellena`, 0x6057) y dibujos de 16x16 (`pinta_dibujo`, 0x4500). La pantalla empieza con todos los puntos encendidos, y dibujar es
apagarlos.

Las curvas son parábolas: cada tramo se calcula con primeras y segundas diferencias, multiplicadas por 1, 3, 5... 31, que
sumadas dan los cuadrados.

## Un golpe, por pasos

`golpe` (0x57A4) prepara tres listas antes de mover la bola, y luego las recorre:

- los pasos en columnas (0xE600) y en filas (0xE700): un punto por paso en el eje largo, y en el otro según una muestra
  distinta para cada uno de los 19 ángulos (0x5DDC);
- la altura en cada paso (0xE800): el arco es una raíz cuadrada, hecha a mano (`raiz`, 0x5D3F).

Cuando el viento, un árbol o una cuesta cambian el rumbo, se rehacen las dos primeras listas y se sigue por donde iba.

`tools/guion.py` hace esas mismas cuentas en Python. El camino que calcula y el que recorre la bola en el cartucho coinciden punto por
punto, salvo donde el juego tira de azar por el camino: el efecto desde el rough, la salida de un búnker y el rebote en un árbol o en
la bandera. En la partida de 18 hoyos de la tarjeta, 47 de los 51 golpes salen iguales; de los otros cuatro, tres son desde el rough y uno da en la bandera.

## El azar

Dos números de 8 bits (0xE000), que empiezan a cero al encender. Cada lectura de los mandos gasta uno
(`azar`, 0x47B1), así que depende de lo que se haya tardado en cada pantalla.

## La RAM

| dirección | qué hay |
|---|---|
| 0xE000 | el azar; en 0xE002, el punto que se mira o se pinta |
| 0xE055 | el palo; 0xE056 y 0xE057, la fila y la columna de la bola; 0xE059, su dirección |
| 0xE06A | dónde está la bola; 0xE06B y 0xE06C, el agujero |
| 0xE071 | golpes del hoyo; 0xE074, resultado; los del otro jugador, en 0xE09D y 0xE09E |
| 0xE07F | por dónde van los datos de los hoyos |
| 0xE09F | el estado: quién tira, quién ha llegado al green, quién ha acabado y el modo |
| 0xE100 | los puntos del contorno |
| 0xE600 | las listas de pasos y, en 0xE800, la de alturas |
| 0xE901 | la tarjeta |
| 0xEA00 | el mapa de cuestas del green |
| 0xEE00 | los sprites |
| 0xF002 | los datos del hoyo, copiados de la ROM |

## Las herramientas

- `tools/z80trace.py` traza el flujo desde los puntos de entrada de `src/minigolf.entries`; `tools/mkasm.py`
  escribe el listado con las notas de `src/minigolf.notes`.
- `tools/cartucho_run.py` ejecuta el cartucho en un Z80 escrito en Python, con el VDP de `tools/vdp.py`. Los
  tiempos de las rutinas de la BIOS están contados a mano: el ritmo de las GIF es aproximado.
- `tools/formatos.py` lee la ROM sin ejecutarla y dibuja cada pantalla con las mismas reglas que el juego; `tests/test_formatos.py`
  la compara con la VRAM del cartucho en marcha.
- `tools/guion.py` calcula los golpes y `tools/escenas.py` graba las GIF; `tools/imagenes.py` y `tools/sonidos.py`
  hacen las imágenes y los MP3.
