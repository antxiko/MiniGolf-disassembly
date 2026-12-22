# Secretos y fallos

Lo que el código hace distinto de lo que parece, y lo que está en la ROM y no se usa. Cada cosa con su dirección; casi todas se
comprueban en los tests.

## La bola que bota en el agua

![La bola bota en el agua](../imagenes/bota.gif)

Con el W1 y casi toda la fuerza (116 de 120 o más), si la bola cae al agua hay casi una posibilidad entre cuatro de que
bote y siga, como una piedra plana (`bota_en_el_agua`, 0x5A2D). Una sola vez por golpe. Aquí, en el hoyo 8; el número al azar se ha elegido en la RAM.

## Empezar con SELECT

En la portada, SELECT también entra al menú (0x4174), y cambia algo que el juego no dice: en vez de proponer un palo por la
distancia, propone en cada golpe el último que usó ese jugador, o el W1 al empezar el hoyo (0x696B). Vale hasta la partida siguiente.

## Pac-Man, dos veces

La marca del menú es un Pac-Man (0x4E76), y el tercer lago también. Ese lago solo está en el hoyo 11.

## WINNER IS PLAYER 1, siempre

Al acabar una partida a golpes, el juego escribe quién ha ganado y se va a la portada sin esperar (0x64AB): el mensaje dura
menos de dos cuadros. Además no mira quién es: el 1 solo se cambia por un 2 en match play. No se nota precisamente porque no da
tiempo a leerlo; el ganador se ve en la tarjeta, que sale antes.

## El viento de cero también empuja

El giro del viento es como poco de una dirección (0x5F6C), aunque la velocidad sea 0,0 o sople justo a favor. Un golpe
recto con un hierro o una madera se tuerce siempre; el PW y el putter, no.

## El SW llega más lejos que el PW

El SW es el palo de los búnkers, el más alto de todos, y aun así alcanza 29 puntos contra los 27 del PW (0x5C25).

## Los metros no son una medida

Con el W1 a tope, la bola avanza lo mismo en pantalla en todos los hoyos. Pero los metros de cada hoyo están puestos a
mano, y el mismo golpe vale más metros en unos que en otros.

## Un borde que no para

En el green, la bola que llega al borde de la pantalla se para. En el de la izquierda, no: falta el salto que tienen los otros tres (0x7072).

## Cuentas que fallan por poco

- La división falla cuando el divisor pasa de 127: si el resto se sale de ocho bits, no lo resta (`divide`, 0x4693). El
  juego divide entre 255 para calcular los pasos de cada golpe (0x61CD), y en una cuarta parte de los casos sale uno de menos.
- Las direcciones van de la 1 a la 76. Cuando el viento, una cuesta o el agujero hacen dar la vuelta a la cuenta, se suman o
  se restan 75 en vez de 76 (0x5F82, 0x76E5), y la bola se tuerce una dirección de más. El resto del juego lo hace bien.

## Lo que sobra

- Una rutina que enciende un punto, gemela de la que los apaga (`enciende_punto`, 0x4665): no la llama nadie.
- Otra que escribe un byte en hexadecimal (`pinta_hexadecimal`, 0x4795), de las que se usan para depurar.
- Un renglón de más detrás de los colores del título (0x48E2), un byte suelto tras la cabecera (0x4010) y un 0xFC tras el último hoyo (0x7C4D).
- Cuatro variables que se escriben y no se leen (0xE060, 0xE061, 0xE078 y 0xE083).
- 12 bytes a 0xFF al final (0x7FF4): es todo lo que quedaba libre.
