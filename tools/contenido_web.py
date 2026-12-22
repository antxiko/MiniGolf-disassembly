#!/usr/bin/env python3
"""EL CONTENIDO de la web de este cartucho: lo unico que es de este juego.

jekyll.py y make_web.py son la maquinaria y no llevan dentro el nombre de
ningun juego: lo leen de aqui.

Las cifras estan medidas con las herramientas de tools/: CODIGO y DATOS los imprime tools/presupuesto.py
(make sanity), sobre los 16 KB del cartucho; INSTRUCCIONES, COMENTARIOS y RUTINAS los da tools/densidad.py
(make densidad: "de N" rutinas, "N instrucciones, M comentarios").
"""

NOMBRE = "Mini Golf"
EDITOR = "Namcot"
ANIO = 1985
REPOSITORIO = "https://github.com/antxiko/MiniGolf-disassembly"
SHA1 = "d2bf27695023a3e7daaeab1cb76572f2c412de1e"          # minigolf.rom

CODIGO = 11206
DATOS = 5178
RUTINAS = 620
INSTRUCCIONES = 5222
COMENTARIOS = 2502


def densidad(idioma):
    """El porcentaje comentado, con la coma o el punto de cada idioma."""
    d = "%.1f" % (100.0 * COMENTARIOS / INSTRUCCIONES)
    return d.replace(".", ",") if idioma == "es" else d


PIE_LEGAL = {
    "es": "<em>Mini Golf</em> lo public&oacute; Namcot en 1985 para MSX, en un cartucho de 16 KB. Todos los derechos "
          "sobre el juego siguen siendo de sus titulares. Este trabajo es de preservaci&oacute;n, estudio y "
          "documentaci&oacute;n, y la imagen de la ROM no se distribuye.",
    "en": "<em>Mini Golf</em> was published by Namcot in 1985 for the MSX, on a 16 KB cartridge. All rights in the "
          "game remain with their holders. This is preservation, study and documentation work, and the ROM image is "
          "not distributed.",
}

PORTADA = {
    "es": dict(
        titulo="Mini Golf - desensamblado comentado",
        claim="Dieciocho hoyos, trece palos, viento, b&uacute;nkers y lagos en 16 KB, desmontados y comentados enteros. "
              "Un juego que dibuja cada hoyo con curvas y luego mira el color de la pantalla para saber d&oacute;nde ha "
              "ca&iacute;do la bola; las reglas del vuelo, del viento y de las cuestas, tan claras que un guion juega "
              "los hoyos sin fallar un punto; una bola que a veces bota en el agua, una opci&oacute;n escondida en la "
              "portada y dos Pac-Man. Todas las im&aacute;genes y los sonidos salen de leer la ROM o de ejecutarla.",
        ficha=["Namcot - <b>(c) 1985</b>", "Cartucho de <b>16 KB</b>", "<b>MSX</b>", "Volcado <b>d2bf2769...</b>"],
        aviso="<b>Aqu&iacute; no hay capturas.</b> Cada imagen sale de <b>leer la ROM</b> o de <b>ejecutarla</b> en un "
              "Z80 escrito en Python; el t&iacute;tulo, los 18 hoyos, los 18 greens y la tarjeta le&iacute;dos de la "
              "ROM coinciden byte a byte con lo que pinta el cartucho.",
    ),
    "en": dict(
        titulo="Mini Golf - commented disassembly",
        claim="Eighteen holes, thirteen clubs, wind, bunkers and lakes in 16 KB, taken apart and commented in full. A "
              "game that draws each hole with curves and then looks at the colour of the screen to know where the ball "
              "landed; the rules of flight, wind and slopes, so clear that a script plays the holes without missing a "
              "dot; a ball that sometimes skips on water, an option hidden on the title screen and two Pac-Men. Every "
              "picture and sound comes from reading the ROM or running it.",
        ficha=["Namcot - <b>(c) 1985</b>", "<b>16 KB</b> cartridge", "<b>MSX</b>", "Dump <b>d2bf2769...</b>"],
        aviso="<b>There are no screenshots here.</b> Every picture comes from <b>reading the ROM</b> or <b>running it</b> "
              "on a Z80 written in Python; the title, the 18 holes, the 18 greens and the scorecard read from the ROM "
              "match what the cartridge draws byte for byte.",
    ),
}

PAGINAS = [
    [("THE-GAME.html", "LA-PARTIDA.html", "The game", "La partida",
      "the three modes, the clubs, the wind and the spin, where the ball lands, the score and the two-player game, with "
      "holes played in our emulator",
      "los tres modos, los palos, el viento y el efecto, d&oacute;nde cae la bola, el resultado y los dos jugadores, con "
      "hoyos jugados en nuestro emulador"),
     ("THE-HOLES.html", "LOS-HOYOS.html", "The holes", "Los hoyos",
      "all 18 drawn from the ROM, and how one is drawn", "los 18 dibujados desde la ROM, y c&oacute;mo se dibuja uno"),
     ("THE-GREENS.html", "LOS-GREENS.html", "The greens", "Los greens",
      "all 18 with their slopes, and what the cup does", "los 18 con sus cuestas, y lo que hace el agujero"),
     ("THE-GRAPHICS.html", "LOS-DIBUJOS.html", "The graphics", "Los dibujos",
      "the ball in seven sizes, the 76 arrows, the course and the letters",
      "la bola en siete tama&ntilde;os, las 76 flechas, el campo y las letras"),
     ("THE-TEXTS.html", "LOS-TEXTOS.html", "The texts", "Los textos",
      "every text in the ROM, with its meaning", "todos los textos de la ROM, traducidos"),
     ("THE-SOUND.html", "EL-SONIDO.html", "The sound", "El sonido",
      "the seven sounds, in MP3", "los siete sonidos, en MP3")],
    [("SECRETS-AND-BUGS.html", "SECRETOS-Y-FALLOS.html", "Secrets and bugs", "Secretos y fallos",
      "the ball that skips on water, the hidden SELECT, the winner nobody gets to read, a zero wind that pushes",
      "la bola que bota en el agua, el SELECT escondido, el ganador que no da tiempo a leer, un viento de cero que "
      "empuja")],
    [("UNDER-THE-HOOD.html", "POR-DENTRO.html", "Under the hood", "Por dentro",
      "rebuilding the ROM, the screen as a map, the shot step by step, the RAM and the tools",
      "rehacer la ROM, la pantalla como mapa, el golpe por pasos, la RAM y las herramientas")],
]

# Repositorio nuevo: no hay paginas viejas que redirigir.
VIEJAS = {}

LOGOTIPO = "titulo.png"
