# Los textos

Todos los textos de la ROM, leídos con `tools/formatos.py` (`textos`). Ya están en inglés; aquí van con su traducción. Los del título y
el menú están en ASCII; los de la partida usan una numeración propia, con el alfabeto repetido en blanco y en rojo, y por eso hay
mensajes de dos colores.

| Dirección | Original | Castellano | Dónde |
|---|---|---|---|
| 0x488E | PRESENTS | PRESENTA | título |
| 0x4897 | (C) 1985 NAMCO LTD. | (C) 1985 NAMCO LTD. | título |
| 0x48A9 | ALL RIGHTS RESERVED | TODOS LOS DERECHOS RESERVADOS | título |
| 0x48BD | PUSH SPACE KEY | PULSA LA BARRA ESPACIADORA | título |
| 0x40D7 | SELECT GAME MODE | ELIGE EL MODO DE JUEGO | menú |
| 0x40E8 | ONE PLAYER | UN JUGADOR | menú |
| 0x40F4 | STROKE PLAY | DOS JUGADORES, A GOLPES | menú |
| 0x4100 | MATCH PLAY | DOS JUGADORES, A HOYOS | menú |
| 0x5411 | NO. | N.º (el hoyo) | panel |
| 0x5434 | m | m (metros) | panel, tras la distancia |
| 0x5451 | PAR | PAR | panel |
| 0x5418 | SCORE | RESULTADO (golpes sobre el par, o hoyos de ventaja) | panel |
| 0x5438 | SHOT | GOLPE | panel |
| 0x5458 | CLUB | PALO | panel |
| 0x611D | WAIT A MOMENT | ESPERA UN MOMENTO | mientras dibuja el hoyo |
| 0x6809 | SELECT CLUB | ELIGE EL PALO | elegir palo |
| 0x6B63 | SELECT DIRECTION | ELIGE LA DIRECCIÓN | elegir dirección |
| 0x6CD7 | SELECT POWER | ELIGE LA FUERZA | elegir fuerza |
| 0x665F | INTO BUNKER | EN UN BÚNKER | dónde ha caído |
| 0x666B | ON FAIRWAY | EN LA CALLE | dónde ha caído |
| 0x6676 | ON ROUGH | EN EL ROUGH | dónde ha caído |
| 0x667F | UNDER TREE | BAJO UN ÁRBOL | dónde ha caído |
| 0x5EED | INTO WATERHAZARD | AL AGUA | al agua |
| 0x5EFE | PENALTY +1 | UN GOLPE DE CASTIGO | al agua |
| 0x5F0F | OB. PENALTY +1 | FUERA DE LÍMITES, UN GOLPE DE CASTIGO | fuera de límites |
| 0x65BD | CHIP IN | DENTRO SIN PASAR POR EL GREEN | dentro sin pasar por el green |
| 0x66C6 | HOLE IN ONE | HOYO EN UNO | de un golpe |
| 0x66D7 | CONGRATULATIONS | ENHORABUENA | de un golpe |
| 0x743F | NICE ALBATROSS | BUEN ALBATROS (tres bajo par) | resultado del hoyo |
| 0x7450 | NICE EAGLE | BUEN EAGLE (dos bajo par) | resultado del hoyo |
| 0x7461 | NICE BIRDIE | BUEN BIRDIE (uno bajo par) | resultado del hoyo |
| 0x7472 | NICE PAR | BUEN PAR | resultado del hoyo |
| 0x7483 | BOGEY | BOGEY (uno sobre par) | resultado del hoyo |
| 0x7494 | DOUBLE BOGEY | DOBLE BOGEY (dos sobre par) | resultado del hoyo |
| 0x74A5 | TRIPLE BOGEY | TRIPLE BOGEY (tres sobre par) | resultado del hoyo |
| 0x74B6 | FIGHT | ¡ÁNIMO! (cuatro o más sobre par) | resultado del hoyo |
| 0x74F7 | OVER TIMES | DEMASIADOS GOLPES | demasiados golpes |
| 0x743A | EVEN | IGUALADO | resultado: en el par |
| 0x659B | THIS HOLE FOR 1P | ESTE HOYO, PARA EL 1 (o el 2) | match play |
| 0x65AC | THIS HOLE IS DRAW | ESTE HOYO, EMPATE | match play |
| 0x719D | HIS BALL IS OK ? | ¿DAS POR BUENA SU BOLA? | match play |
| 0x64C8 | WINNER IS PLAYER1 | GANA EL JUGADOR 1 (o el 2) | final de dos jugadores |
| 0x64D9 | ENTER PLAY OFF | EMPIEZA EL DESEMPATE | empate en match play |
| 0x673D | GAME OVER | FIN DE LA PARTIDA | final |
| 0x7F69 | OUT | IDA (los nueve primeros) | tarjeta |
| 0x7F6D | IN | VUELTA (los nueve últimos) | tarjeta |
| 0x7F71 | TOTAL | TOTAL | tarjeta |
| 0x7F77 | BEST SCORE | MEJOR RESULTADO | tarjeta |
| 0x7C60 | HALF TIME | MITAD DEL RECORRIDO | tarjeta, tras el hoyo 9 |
| 0x7C57 | GAME OVER | FIN DE LA PARTIDA | tarjeta, tras el 18 |
| 0x7C69 | PLAY OFF | DESEMPATE | tarjeta, tras el 18, si empatan |
| 0x7C72 | PUSH SPACE KEY | PULSA LA BARRA ESPACIADORA | tarjeta |
