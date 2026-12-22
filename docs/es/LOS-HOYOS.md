# Los hoyos

Los 18 hoyos, a su tamaño real, dibujados desde la ROM con las mismas reglas que el juego (`formatos.pantalla_hoyo`) y
cotejados con la VRAM del cartucho: 0 bytes distintos en los 18. El agujero cae cada vez en un sitio, dentro de un
cuadro de 7 por 10 puntos (0x62C3); aquí está en medio y sin viento.

| | | |
|---|---|---|
| ![Hoyo 1](../imagenes/hoyo_01.png) | ![Hoyo 2](../imagenes/hoyo_02.png) | ![Hoyo 3](../imagenes/hoyo_03.png) |
| 1: par 4, 341 m | 2: par 4, 322 m | 3: par 5, 503 m |
| ![Hoyo 4](../imagenes/hoyo_04.png) | ![Hoyo 5](../imagenes/hoyo_05.png) | ![Hoyo 6](../imagenes/hoyo_06.png) |
| 4: par 3, 161 m | 5: par 4, 288 m | 6: par 4, 311 m |
| ![Hoyo 7](../imagenes/hoyo_07.png) | ![Hoyo 8](../imagenes/hoyo_08.png) | ![Hoyo 9](../imagenes/hoyo_09.png) |
| 7: par 5, 487 m | 8: par 3, 151 m | 9: par 4, 292 m |
| ![Hoyo 10](../imagenes/hoyo_10.png) | ![Hoyo 11](../imagenes/hoyo_11.png) | ![Hoyo 12](../imagenes/hoyo_12.png) |
| 10: par 4, 242 m | 11: par 5, 559 m | 12: par 4, 295 m |
| ![Hoyo 13](../imagenes/hoyo_13.png) | ![Hoyo 14](../imagenes/hoyo_14.png) | ![Hoyo 15](../imagenes/hoyo_15.png) |
| 13: par 4, 353 m | 14: par 3, 158 m | 15: par 4, 300 m |
| ![Hoyo 16](../imagenes/hoyo_16.png) | ![Hoyo 17](../imagenes/hoyo_17.png) | ![Hoyo 18](../imagenes/hoyo_18.png) |
| 16: par 4, 338 m | 17: par 3, 175 m | 18: par 5, 445 m |

En total, 5.721 metros y par 72. Lo de fuera del campo es amarillo y negro en los nueve primeros y amarillo y azul claro en los
nueve últimos (`color_fuera`, 0x4E0F).

## Cómo se dibuja uno

![El hoyo 1 dibujándose](../imagenes/dibujo_hoyo.gif)

Un hoyo ocupa entre 40 y 81 bytes (`hoyo_1`, 0x7717). No es un mapa, sino una lista:

- el par y las tres cifras de los metros;
- los puntos del contorno de la calle, que el juego une con curvas (`curva`, 0x49D1): cada tramo va del punto medio de un lado
  al del siguiente, en 16 rectas;
- desde dónde rellenar, la salida y el green;
- los búnkers y los lagos, cada uno con su tipo, de cuatro, y su sitio;
- un pino y los demás árboles.

El borde del rough no está en la ROM: el juego busca, columna a columna, dónde empieza y acaba lo dibujado, pone los
puntos a unos doce de distancia y los une con otra curva (`pinta_fuera`, 0x4B43). Lo que queda más allá se llena de
cuadritos, y esos cuadritos son la regla: la bola está fuera de límites si los ocho puntos que la rodean están
encendidos uno sí y otro no (`mira_alrededor`, 0x6014).

Los metros del panel son solo un número, no una medida del dibujo: en el hoyo 10, de la salida al green hay 120 puntos de
pantalla para 242 metros; en el 1, 123 puntos para 341.
