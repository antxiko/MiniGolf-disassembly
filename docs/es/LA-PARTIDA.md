# La partida

[![El título](../imagenes/titulo.png)](../imagenes/titulo_1x1.png)
![El título dibujándose](../imagenes/titulo.gif)

El título no está guardado como dibujo: el cartucho traza las letras con líneas, punto a punto y a la vista, y rellena
con un cubo de pintura las cuatro de MINI (`pinta_titulo`, 0x47CD).

[![El menú](../imagenes/menu.png)](../imagenes/menu_1x1.png)

Hay tres modos: un jugador, dos jugadores a golpes (gana quien haga menos en total) y dos jugadores a hoyos o match play
(gana quien se lleve más hoyos). La marca del menú es un Pac-Man (0x4E76).

Se juega con los cursores y ESPACIO o Z; la X es el segundo botón, el que vuelve atrás. También valen los mandos, y con
dos jugadores cada uno usa el suyo (`lee_mandos`, 0x5692).

## Un hoyo

![El hoyo 1 entero](../imagenes/partida.gif)

El hoyo 1 en tres golpes, uno bajo par, sin tocar nada: el cartucho corre en nuestro Z80 y `tools/guion.py`
calcula cada golpe con las reglas del listado. Este es el 18, un par 5. En esta GIF y en
varias de las de abajo se va directamente al hoyo, cambiando en la RAM el puntero a sus datos:

![El hoyo 18 entero](../imagenes/partida_18.gif)

Cada golpe son tres elecciones:

1. **El palo** (`pide_palo`, 0x6775). El juego propone uno por la distancia al agujero (0x69BC); en un búnker, siempre el SW.
2. **La dirección** (`pide_direccion`, 0x6B74), entre 76. Izquierda y derecha la mueven de una en una; arriba y abajo, un
   cuarto de vuelta. La flecha sale apuntando al agujero, pero solo en ocho rumbos. En los hoyos 6 y 11, que doblan, la del
   primer golpe apunta arriba a la derecha (0x69B6).
3. **La fuerza** (`pide_fuerza`, 0x6CE8): una barra que sube y baja sola, de 0 a 120. Mientras se mueve se elige el efecto.

## Los palos

[![El vuelo de cada palo](../imagenes/vuelos.png)](../imagenes/vuelos_1x1.png)

La altura de la bola en cada paso con toda la fuerza: en blanco, por el aire; en amarillo, rodando. La bola sube recta un
tercio del golpe, cae en arco otro tercio, bota hasta dos veces y rueda (`alturas`, 0x5D60).

| Palo | Alcance, en puntos de pantalla | Altura máxima |
|---|---|---|
| PT (putter) | 14 | 0 |
| SW | 29 | 40 |
| PW | 27 | 8 |
| I9 (hierro 9) | 45 | 40 |
| I8 | 50 | 40 |
| I7 | 55 | 39 |
| I6 | 59 | 38 |
| I5 | 64 | 39 |
| I4 | 68 | 37 |
| I3 | 73 | 37 |
| W5 (madera 5) | 86 | 37 |
| W3 | 95 | 36 |
| W1 | 105 | 35 |

El alcance se multiplica por la fuerza, y luego por un tanto por ciento al azar, del 91 al 100 (`golpe_azar`, 0x5862).
Nunca sale igual dos veces, y nunca da más de lo que dice la tabla. El PW es el golpe rastrero: ni el viento ni el efecto lo mueven.

## El viento y el efecto

La veleta marca hacia dónde sopla, y debajo va la velocidad, de 0,0 a 9,9 metros. Cambia en cada hoyo. El viento no
empuja todo el rato: gira la bola una sola vez, justo a la mitad del golpe (`viento`, 0x5F20), entre 1 y 7 direcciones
de las 76. De lado empuja más que de cara. Solo cuentan las unidades: los decimales se ven y no hacen nada.

[![Los efectos](../imagenes/efectos.png)](../imagenes/efectos_1x1.png)

El efecto se suma en ese mismo momento (`efecto`, 0x5FA6): de 1 a 3 direcciones los suaves y de 4 a 6 los fuertes, al azar. El
último, la flecha hacia abajo, no se puede elegir con las maderas: la bola no se desvía y, con el SW y los hierros, deshace
hacia atrás parte de lo que iba a rodar.

![El efecto hacia atrás](../imagenes/atras.gif)

## Dónde cae

El juego no guarda un mapa del terreno: mira el color del punto que tiene la bola debajo (`mira_suelo`, 0x5E49).

- **Rough** (amarillo). El efecto que se haya elegido no vale: lo pone el azar (0x57BD), y con una madera puede salir
  uno de los fuertes.
- **Búnker** (gris). La bola se queda donde cae. Al salir, la dirección baila; con el SW o el PW no pasa nada más,
  pero con los demás palos se pierde una cuarta parte del golpe, y a veces la mitad de lo que queda: con el W1, una de cada diez
  veces, o una de cada cinco si tiene el borde a siete pasos o menos (`golpe_fallo`, 0x5855).
- **Árboles.** El tronco para la bola a cualquier altura, y sale hacia cualquier lado. La copa, solo si va entre 5 y 15 de
  altura: más alta pasa por encima, y más baja pasa por debajo y no se ve (`paso_arboles`, 0x59DE).
- **Agua.** Un golpe más. El juego prueba 38 direcciones y saca la bola por la orilla más cercana
  (`saca_del_agua`, 0x5ABE).
- **Fuera de límites** (los cuadritos). Un golpe más y la bola vuelve a donde estaba (`fuera_de_limites`, 0x5B5F).
- **La bandera.** Si la bola pasa justo por el agujero a menos de ocho de altura, da en ella y rebota (0x596B).

![Un búnker](../imagenes/bunker.gif)
![Un árbol](../imagenes/arbol.gif)
![Al agua](../imagenes/agua.gif)
![Fuera de límites](../imagenes/fuera.gif)

Si la bola se para justo en el agujero sin pasar por el green, es CHIP IN; si además era el primer golpe, HOLE IN ONE.

![Un hoyo en uno](../imagenes/hoyo_en_uno.gif)

Este hoyo en uno, en el 4, tampoco está preparado: salió en la partida de 18 hoyos que jugó el guion.

## El resultado

Un jugador, o dos a golpes, ven el resultado sobre el par: ALBATROSS con tres menos, EAGLE, BIRDIE, PAR, BOGEY, DOUBLE BOGEY,
TRIPLE BOGEY y, de cuatro en adelante, FIGHT (`mensaje_resultado`, 0x72D9). No se puede dar más de siete golpes sobre el par:
al llegar ahí sale OVER TIMES y se apuntan esos (0x73A6).

![La tarjeta](../imagenes/tarjeta.gif)
[![La tarjeta](../imagenes/tarjeta.png)](../imagenes/tarjeta_1x1.png)

La tarjeta sale tras el hoyo 9 y tras el 18, menos en match play. Esta es la de una partida entera del guion:
51 golpes, 21 bajo par. En la GIF, los golpes se han puesto en la RAM (0xE901), y el marcador en la VRAM, para no repetir la partida. El mejor resultado empieza en 72,
el par del campo, y se pierde al apagar.

## Con dos jugadores

Tira el que esté más lejos del agujero; a la misma distancia, el que ganó el último hoyo (`quien_tira`, 0x6E07).
En match play se puede dar por metida la bola del contrario: con los dos en el green, si está a menos de 40 puntos; con uno ya dentro, si al otro
solo le queda empatar. El juego pregunta
HIS BALL IS OK ?, un botón es que sí y una dirección que no (`da_por_buena`, 0x70F8). La partida se acaba en cuanto la ventaja
no se puede remontar (`mira_ventaja`, 0x670D).

![Match play](../imagenes/match.gif)

Aquí las dos bolas se han puesto en el green del hoyo 17 desde la RAM, con el jugador 1 un hoyo por delante. El 2 se queda corto, el 1 le da la bola por buena y mete la suya.

Si acaban empatados, se juegan otra vez los hoyos 16, 17 y 18 hasta que uno gane uno (`mira_desempate`, 0x6456). En el
desempate se cuenta como en match play, aunque la partida fuera a golpes.
