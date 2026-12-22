# Los dibujos

Todo sale de leer la ROM con `tools/formatos.py`. Al pinchar, a su tamaño real.

## La bola

[![Los sprites](../imagenes/sprites.png)](../imagenes/sprites_1x1.png)

La altura se cuenta con el tamaño: la bola tiene siete dibujos, uno cada seis puntos de altura (0x54C6), y sube por la pantalla
esos mismos puntos. Debajo va la sombra, que encoge y por encima de 24 desaparece (0x55A6). En la última fila,
las dos salpicaduras y la bandera. Con dos jugadores, la bola del 1 es blanca y la del 2, roja (`cambia_colores`, 0x6869).

## La flecha

[![Las 76 flechas](../imagenes/flechas.png)](../imagenes/flechas_1x1.png)

La flecha de apuntar y la del viento no están en la ROM. El juego las traza cada vez con la misma rutina de líneas del
título, en cuatro caracteres que no se ven, y copia el resultado a un sprite (`dibuja_flecha`, 0x6A93). Estas son las 76.

## El campo

[![Los dibujos del campo](../imagenes/dibujos.png)](../imagenes/dibujos_1x1.png)

El árbol, el pino, el green y la salida; los cuatro búnkers y los cuatro lagos. El tercer lago es un Pac-Man, y sale una
sola vez, en el hoyo 11.

Se ponen encima de lo que haya punto a punto (`pinta_dibujo`, 0x4500). En SCREEN 2 cada fila de ocho puntos solo
admite dos colores, así que la rutina elige con cuál de los dos de antes se queda.

## Las letras

[![Los caracteres de la partida](../imagenes/letras.png)](../imagenes/letras_1x1.png)

Los 192 primeros caracteres durante la partida: el alfabeto tres veces, en blanco, en rojo y en negro sobre gris para el
panel, y los trozos del marco y de la veleta, un gallo. En el hueco de la J hay un punto y en el de la Q una "m": ningún texto del
juego usa esas dos letras.
