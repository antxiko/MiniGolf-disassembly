# Los greens

Cuando la bola de todos está en el green, la pantalla se acerca: ocho puntos por cada uno de los de antes. El contorno es
siempre el mismo (0x6EB8); lo que cambia en cada hoyo son las cuestas. Aquí están los 18, a su tamaño real, dibujados desde la
ROM (`formatos.pantalla_green`) y cotejados con la VRAM del cartucho: 0 bytes distintos.

| | | |
|---|---|---|
| ![Green del hoyo 1](../imagenes/green_01.png) | ![Green del hoyo 2](../imagenes/green_02.png) | ![Green del hoyo 3](../imagenes/green_03.png) |
| Hoyo 1 | Hoyo 2 | Hoyo 3 |
| ![Green del hoyo 4](../imagenes/green_04.png) | ![Green del hoyo 5](../imagenes/green_05.png) | ![Green del hoyo 6](../imagenes/green_06.png) |
| Hoyo 4 | Hoyo 5 | Hoyo 6 |
| ![Green del hoyo 7](../imagenes/green_07.png) | ![Green del hoyo 8](../imagenes/green_08.png) | ![Green del hoyo 9](../imagenes/green_09.png) |
| Hoyo 7 | Hoyo 8 | Hoyo 9 |
| ![Green del hoyo 10](../imagenes/green_10.png) | ![Green del hoyo 11](../imagenes/green_11.png) | ![Green del hoyo 12](../imagenes/green_12.png) |
| Hoyo 10 | Hoyo 11 | Hoyo 12 |
| ![Green del hoyo 13](../imagenes/green_13.png) | ![Green del hoyo 14](../imagenes/green_14.png) | ![Green del hoyo 15](../imagenes/green_15.png) |
| Hoyo 13 | Hoyo 14 | Hoyo 15 |
| ![Green del hoyo 16](../imagenes/green_16.png) | ![Green del hoyo 17](../imagenes/green_17.png) | ![Green del hoyo 18](../imagenes/green_18.png) |
| Hoyo 16 | Hoyo 17 | Hoyo 18 |

El 1 no tiene cuestas; los demás, entre cinco y diez.

## Las cuestas

[![Las cuatro cuestas](../imagenes/cuestas.png)](../imagenes/cuestas_1x1.png)

Cada cuesta son dos bytes: hacia dónde baja y dónde va. Ocupa 20 casillas de ocho por ocho en cuatro filas, de cuatro, seis, seis y cuatro
(`pinta_cuestas`, 0x7569). El juego no tiene física para ellas: cada 12 pasos sobre una cuesta usa la rutina del viento, con la
cuesta como si soplara hacia abajo, y la bola gira (`pisa_cuesta`, 0x7642).

La bola frena: cada ocho pasos espera un poco más entre uno y otro (0x7043). Esa espera hace de velocidad del
viento, así que cuanto más despacio va, más la tuerce la cuesta. Con un golpe fuerte se nota mucho menos.

## El agujero

Para que entre, la bola tiene que pararse encima, y cada paso sobre el agujero le gasta dos (0x7009). Si llega con fuerza y lo
cruza, sale girada nueve direcciones, 43 grados (`roza_agujero`, 0x7693). Y si le quedan 15 pasos o más, además **salta** por
encima (`salta_agujero`, 0x708A), una sola vez por golpe.

![Salta por encima](../imagenes/salta.gif)
![Roza el agujero](../imagenes/roza.gif)

Los dos golpes están buscados con `guion.patea`, y la bola se ha puesto en su sitio desde la RAM.

En el green no hay azar: con la misma bola, la misma dirección y la misma fuerza, el golpe sale siempre igual. Solo se sortea, al
llegar, hasta siete puntos de más hacia la derecha en el sitio de la bola (`amplia_bola`, 0x45E7).
