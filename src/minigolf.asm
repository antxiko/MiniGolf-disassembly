; ==========================================================================
; Mini Golf - ROM de 16 KB
; ==========================================================================
; Generado por tools/mkasm.py a partir del trazado de flujo real.
; Los comentarios provienen de tools/../src/*.notes y estan anclados a
; direccion, de modo que sobreviven a un retrazado.
; ==========================================================================

	org 0x04000


; ----------------------------------------------------------------------
; Direcciones que solo aparecen como VALOR -en un `ld`, no en
; un salto-: son punteros que el codigo se pasa o numeros que
; casualmente coinciden con una direccion. No hay nada que
; trazar en ellas; el equ existe para que el listado ensamble.
; ----------------------------------------------------------------------
l5c24h:	equ 0x05c24
l6b2ch:	equ 0x06b2c
l72bdh:	equ 0x072bd
l761ah:	equ 0x0761a
l7711h:	equ 0x07711

; ----------------------------------------------------------------------
; DATOS cabecera: Cabecera del cartucho: AB, INIT 0x4011
;   0x4000..0x4010  (16 bytes)
DATA_cabecera:
	defb 041h,042h,011h,040h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 4000  AB.@............

; ----------------------------------------------------------------------
; DATOS byte_suelto: Un 0x0C entre la cabecera y el INIT: no lo lee nadie
;   0x4010..0x4011  (1 bytes)
DATA_byte_suelto:
	defb 00ch	; 4010

; ======================================================================
; CODIGO 0x4011..0x4076  (101 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== ARRANQUE =====
; ----------------------------------------------------------------------
arranque:		; INIT: el cartucho tambien en la pagina 2, los registros del VDP, el PSG callado y la RAM de trabajo a cero
	ld sp,0f000h		;4011   ; la pila, justo debajo de los datos del hoyo
	call 00138h		;4014   ; BIOS RSLREG - Reads the primary slot register | que ranura tiene cada pagina
	rrca			;4017   ; la de la pagina 1, donde esta el cartucho
	rrca			;4018
	and 003h		;4019   ; dos bits
	ld c,a			;401b   ; el numero de ranura a BC
	ld b,000h		;401c
	ld hl,0fcc1h		;401e   ; EXPTBL: si esa ranura esta expandida
	add hl,bc			;4021
	or (hl)			;4022   ; el bit 7 al numero de ranura
	ld e,a			;4023
	ld c,004h		;4024   ; SLTTBL esta cuatro bytes detras
	add hl,bc			;4026
	ld a,(hl)			;4027   ; las subranuras
	and 00ch		;4028   ; la de la pagina 1
	or e			;402a   ; la ranura completa para la BIOS
	ld h,080h		;402b   ; la pagina 2: la misma ranura
	call 00024h		;402d   ; BIOS ENASLT - Switches to specified slot and page definitively
	ld hl,04076h		;4030   ; los ocho registros
	ld bc,00800h		;4033   ; B = 8 registros, C = 0 el primero
arranque_vdp:		; Un registro del VDP
	push bc			;4036
	ld b,(hl)			;4037   ; su valor
	call 00047h		;4038   ; BIOS WRTVDP - Writes data in the VDP-register
	pop bc			;403b
	inc hl			;403c
	inc c			;403d   ; el siguiente
	djnz arranque_vdp		;403e
	ld e,0b8h		;4040   ; los tres tonos abiertos, el ruido cerrado
	ld a,007h		;4042   ; el registro 7, el mezclador
	ld (0e0a9h),a		;4044   ; distinto de 0: el turno manda en que mando se lee
	call 00093h		;4047   ; BIOS WRTPSG - Writes data to PSG-register
	ld hl,00000h		;404a   ; las dos semillas del azar a cero
	ld (0e000h),hl		;404d   ; 0xE000: azar 1 (n = 5n + 1)
	ld hl,0e000h		;4050   ; 0xE000-0xE0FF a cero
	ld de,0e001h		;4053   ; 0xE001: azar 2
	ld bc,000ffh		;4056
	ld (hl),000h		;4059
	ldir		;405b
	ld a,048h		;405d   ; 72 golpes
	ld (0e099h),a		;405f   ; 0xE099: el mejor resultado de 18 hoyos; empieza en 72
	jp portada		;4062   ; la portada
borra_sprites:		; Los 32 sprites fuera de la pantalla: 0xBF en los 128 bytes de atributos
	ld hl,0ee00h		;4065   ; 0xEE00: los atributos de los sprites en RAM: 0 la bola
	ld de,0ee01h		;4068
	ld bc,0007fh		;406b   ; los otros 127
	ld (hl),0bfh		;406e   ; fila 191
	ldir		;4070
	call manda_sprites		;4072
	ret			;4075

; ----------------------------------------------------------------------
; DATOS registros_vdp: Los registros 0-7 del VDP (0x4030): SCREEN 2, nombres
;   0x3C00, colores 0x0000, patrones 0x2000, atributos 0x3F00, sprites en
;   0x1800 de 16x16; R1 = 0x82, con la pantalla apagada y sin interrupcion
;   0x4076..0x407e  (8 bytes)
DATA_registros_vdp:
	defb 002h,082h,00fh,07fh,007h,07eh,003h,000h	; 4076  .....~..

; ======================================================================
; CODIGO 0x407e..0x40d7  (89 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== UTILIDADES =====
; ----------------------------------------------------------------------
espera:		; Espera B veces 0x380 vueltas de un bucle: 7 milesimas y media cada una
	call espera_1		;407e
	djnz espera		;4081   ; otra
	ret			;4083
espera_1:		; Una espera
	push hl			;4084
	push af			;4085
	ld hl,00380h		;4086   ; 896 vueltas
espera_vuelta:		; Contar hacia abajo
	dec hl			;4089
	ld a,l			;408a
	or h			;408b
	jr nz,espera_vuelta		;408c   ; hasta cero
	pop af			;408e
	pop hl			;408f
	ret			;4090
pinta_cielo:		; El color A en los 1.024 primeros bytes: las cuatro filas de arriba
	ld hl,00000h		;4091
	ld bc,00400h		;4094   ; 1.024 bytes
	call 00056h		;4097   ; BIOS FILVRM - Fills VRAM with value
	ret			;409a
borra_seis_filas:		; Las seis primeras filas de nombres, a espacios
	ld hl,03c00h		;409b
	ld bc,000c0h		;409e   ; 192 casillas
	ld a,020h		;40a1   ; el espacio de las letras ASCII
	call 00056h		;40a3   ; BIOS FILVRM - Fills VRAM with value
	ret			;40a6
pinta_campo:		; El color A en las 18 filas de abajo, donde va el campo, y sigue con 0x40B0
	ld hl,00600h		;40a7
	ld bc,01200h		;40aa   ; 4.608 bytes
	call 00056h		;40ad   ; BIOS FILVRM - Fills VRAM with value
llena_campo:		; Todos los puntos del campo encendidos: es lo de fuera de la calle
	ld hl,02600h		;40b0
	ld bc,01200h		;40b3   ; 4.608 bytes
	ld a,0ffh		;40b6   ; los ocho puntos
	call 00056h		;40b8   ; BIOS FILVRM - Fills VRAM with value
	ret			;40bb
manda_sprites:		; Los atributos de los sprites, de la RAM a la VRAM 0x3F00
	ld hl,0ee00h		;40bc   ; 0xEE00: los atributos de los sprites en RAM: 0 la bola
	ld de,03f00h		;40bf
	ld bc,00080h		;40c2   ; 128 bytes
	call 0005ch		;40c5   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ret			;40c8
pinta_texto:		; Un texto en IX, hasta la "z" (0x7A), a la casilla HL
	ld a,(ix+000h)		;40c9   ; una letra
	inc ix		;40cc   ; IX queda detras, para el texto siguiente
	cp 07ah		;40ce   ; la "z" es el final
	ret z			;40d0
	call 0004dh		;40d1   ; BIOS WRTVRM - Writes data in VRAM | a la VRAM
	inc hl			;40d4   ; la casilla de al lado
	jr pinta_texto		;40d5

; ----------------------------------------------------------------------
; DATOS textos_menu: "SELECT GAME MODE", "ONE  PLAYER", "STROKE PLAY" y "MATCH
;   PLAY", cada uno hasta una "z" (0x7A)
;   0x40d7..0x410c  (53 bytes)
DATA_textos_menu:
	defb 053h,045h,04ch,045h,043h,054h,020h,047h,041h,04dh,045h,020h,04dh,04fh,044h,045h	; 40d7  SELECT GAME MODE
	defb 07ah,04fh,04eh,045h,020h,020h,050h,04ch,041h,059h,045h,052h,07ah,053h,054h,052h	; 40e7  zONE  PLAYERzSTR
	defb 04fh,04bh,045h,020h,050h,04ch,041h,059h,07ah,04dh,041h,054h,043h,048h,020h,020h	; 40f7  OKE PLAYzMATCH  
	defb 050h,04ch,041h,059h,07ah	; 4107

; ======================================================================
; CODIGO 0x410c..0x4238  (300 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== PORTADA Y MENU =====
; ----------------------------------------------------------------------
portada:		; Vuelve aqui al acabar cada partida: letras, portada, espera el boton y menu
	ld hl,02000h		;410c   ; los patrones de los tres tercios
	ld bc,01800h		;410f   ; 6.144 bytes
	xor a			;4112   ; a cero
	call 00056h		;4113   ; BIOS FILVRM - Fills VRAM with value
	call borra_sprites		;4116
	call llena_campo		;4119
	ld hl,04e7eh		;411c   ; el punto, las letras y lo que sigue
	ld de,02200h		;411f   ; desde el caracter 0x40
	ld bc,00100h		;4122   ; 32 caracteres
	call 0005ch		;4125   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,04e26h		;4128   ; las cifras
	ld de,02180h		;412b   ; desde el caracter 0x30, su sitio en ASCII
	ld bc,00058h		;412e   ; y el Pac-Man del menu detras
	call 0005ch		;4131   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,04e26h		;4134   ; las cifras otra vez
	ld de,02000h		;4137   ; desde el caracter 0
	ld bc,00050h		;413a
	call 0005ch		;413d   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,04e86h		;4140   ; las letras A-F
	ld de,02050h		;4143   ; desde el caracter 0x0A
	ld bc,00030h		;4146
	call 0005ch		;4149   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,04f56h		;414c   ; el espacio, el (C) y el logotipo de namcot
	ld de,02100h		;414f   ; desde el caracter 0x20
	ld bc,00060h		;4152   ; 12 caracteres
	call 0005ch		;4155   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld b,003h		;4158   ; los tres tercios de la pantalla
	xor a			;415a
	ld hl,03c00h		;415b   ; los nombres
portada_nombres:		; Cada casilla con su caracter: 0 a 255 en cada tercio
	call 0004dh		;415e   ; BIOS WRTVRM - Writes data in VRAM
	inc hl			;4161
	inc a			;4162   ; el siguiente
	jr nz,portada_nombres		;4163   ; 256 veces
	djnz portada_nombres		;4165
	call pinta_titulo		;4167   ; la pantalla del titulo
	call menu_casilla		;416a   ; el menu empieza en 0: esto lo pone en 3
	xor a			;416d   ; valen los dos mandos
	ld (0e0a9h),a		;416e   ; 0xE0A9: 0 en los menus: valen los dos mandos a la vez
	ld (0e0b3h),a		;4171   ; 0xE0B3: 1 si se arranco con SELECT: se guarda el ultimo palo
portada_espera:		; El boton empieza; SELECT tambien, y ademas cambia algo que no se cuenta
	ld a,007h		;4174   ; la fila 7 del teclado
	call 00141h		;4176   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	bit 6,a		;4179   ; el bit 6 es SELECT
	jr nz,L_4183		;417b   ; no esta apretada
	ld hl,0e0b3h		;417d   ; 0xE0B3: 1 si se arranco con SELECT: se guarda el ultimo palo
	inc (hl)			;4180   ; 0xE0B3 = 1: el palo se queda en el ultimo usado
	jr menu		;4181
L_4183:
	call lee_mandos		;4183   ; los mandos
	ld a,(0e008h)		;4186   ; 0xE008: botones: bit 0 el 1 (espacio, Z, A), bit 1 el 2 (X, B)
	and a			;4189
	jr z,portada_espera		;418a   ; nada
	call suelta		;418c   ; a que se suelte
menu:		; Pone la pantalla del menu y sus tres opciones
	call suena_boton		;418f
	call apaga_pantalla		;4192
	ld hl,04e7eh		;4195   ; las letras otra vez, ahora en el segundo tercio
	ld de,02a00h		;4198   ; desde el caracter 0x40
	ld bc,00100h		;419b
	call 0005ch		;419e   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,03c00h		;41a1   ; toda la pantalla
	ld bc,00300h		;41a4   ; 768 casillas
	ld a,020h		;41a7   ; a espacios
	call 00056h		;41a9   ; BIOS FILVRM - Fills VRAM with value
	ld hl,00800h		;41ac   ; el segundo tercio
	ld a,0f0h		;41af   ; blanco sobre negro
	ld bc,00800h		;41b1
	call 00056h		;41b4   ; BIOS FILVRM - Fills VRAM with value
	ld hl,04e76h		;41b7   ; el Pac-Man que marca la opcion
	ld de,029d0h		;41ba   ; caracter 0x3A del segundo tercio
	ld bc,00008h		;41bd
	call 0005ch		;41c0   ; BIOS LDIRVM - Block transfers to VRAM from memory
	xor a			;41c3   ; el espacio
	ld hl,00900h		;41c4   ; su color
	ld bc,00008h		;41c7   ; transparente
	call 00056h		;41ca   ; BIOS FILVRM - Fills VRAM with value
	ld hl,009d0h		;41cd   ; el Pac-Man
	ld bc,00008h		;41d0
	ld a,0b0h		;41d3   ; amarillo
	call 00056h		;41d5   ; BIOS FILVRM - Fills VRAM with value
	ld hl,03e00h		;41d8   ; la fila de abajo del todo
	ld bc,00100h		;41db
	ld a,020h		;41de   ; a espacios
	call 00056h		;41e0   ; BIOS FILVRM - Fills VRAM with value
	ld hl,03cc7h		;41e3   ; SELECT GAME MODE en la fila 6
	ld ix,040d7h		;41e6
	call pinta_texto		;41ea
	ld hl,03d4ah		;41ed   ; ONE PLAYER en la fila 10
	call pinta_texto		;41f0
	ld hl,03d8ah		;41f3   ; STROKE PLAY en la 12
	call pinta_texto		;41f6
	ld hl,03dcah		;41f9   ; MATCH PLAY en la 14
	call pinta_texto		;41fc
	ld hl,03e48h		;41ff   ; PUSH SPACE KEY en la 18
	call pinta_push		;4202
	call enciende_pantalla		;4205
	ld a,001h		;4208   ; empieza en la primera
	ld (0e0a1h),a		;420a   ; 0xE0A1: lo elegido en el menu; luego, los bits fijos del estado
menu_marca:		; El Pac-Man al lado de la opcion elegida
	call menu_casilla		;420d
	ld a,03ah		;4210   ; el Pac-Man
	call 0004dh		;4212   ; BIOS WRTVRM - Writes data in VRAM
	call suelta		;4215   ; a que se suelte la direccion
menu_espera:		; Arriba y abajo cambian de opcion; el boton la elige
	call lee_mandos		;4218
	ld a,(0e008h)		;421b   ; 0xE008: botones: bit 0 el 1 (espacio, Z, A), bit 1 el 2 (X, B)
	and a			;421e
	jr nz,$+28		;421f   ; elegida
	ld a,(0e007h)		;4221   ; 0xE007: direccion pedida: 0 derecha, 2 arriba, 4 izquierda, 6 abajo, impares en diagonal, 8 ninguna
	cp 002h		;4224   ; arriba
	jr nz,L_422E		;4226
	call menu_borra		;4228   ; borra la marca
	dec (hl)			;422b   ; la de antes
	jr menu_marca		;422c
L_422E:
	cp 006h		;422e   ; abajo
	jr nz,menu_espera		;4230
	call menu_borra		;4232   ; borra la marca
	inc (hl)			;4235   ; la siguiente
	jr menu_marca		;4236

; ----------------------------------------------------------------------
; DATOS modos: El estado de cada modo (0xE09F): 0x28 un jugador (el 2 ya ha
;   acabado siempre), 0x40 dos a golpes, 0xC0 dos a hoyos
;   0x4238..0x423b  (3 bytes)
DATA_modos:
	defb 028h,040h,0c0h	; 4238

; ======================================================================
; CODIGO 0x423b..0x4587  (844 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== PREPARA LA PARTIDA =====
; ----------------------------------------------------------------------
menu_elegido:		; Lo elegido pasa a ser el estado de la partida (0x4238) y se cargan las letras y los sprites de la partida
	ld a,(0e0a1h)		;423b   ; 0xE0A1: lo elegido en el menu; luego, los bits fijos del estado
	ld b,a			;423e
	ld hl,04237h		;423f   ; una antes de la tabla
modo_busca:		; La opcion 1, 2 o 3
	inc hl			;4242
	djnz modo_busca		;4243
	ld a,(hl)			;4245   ; 0x28, 0x40 o 0xC0
	ld (0e0a1h),a		;4246   ; 0xE0A1: lo elegido en el menu; luego, los bits fijos del estado
	call suena_boton		;4249   ; suena el boton
	call apaga_pantalla		;424c
	call casillas_campo		;424f   ; las casillas del campo, cada una con su caracter
	call llena_campo		;4252
	ld hl,0e0a9h		;4255   ; 0xE0A9: 0 en los menus: valen los dos mandos a la vez
	inc (hl)			;4258   ; desde ahora cada jugador con su mando
	ld hl,00000h		;4259   ; los colores de las cifras y las primeras letras
	ld bc,00180h		;425c   ; 48 caracteres
	ld a,0f1h		;425f   ; blanco sobre negro
	call 00056h		;4261   ; BIOS FILVRM - Fills VRAM with value
	ld hl,00180h		;4264   ; las segundas: rojo
	ld bc,00180h		;4267
	ld a,081h		;426a   ; rojo sobre negro
	call 00056h		;426c   ; BIOS FILVRM - Fills VRAM with value
	ld hl,00300h		;426f   ; las cifras del marco: gris
	ld bc,00180h		;4272
	ld a,01eh		;4275   ; negro sobre gris
	call 00056h		;4277   ; BIOS FILVRM - Fills VRAM with value
	ld hl,00480h		;427a   ; los trozos del marco
	ld bc,00080h		;427d   ; 16 caracteres
	ld a,0e1h		;4280   ; gris sobre negro
	call 00056h		;4282   ; BIOS FILVRM - Fills VRAM with value
	ld hl,00500h		;4285   ; los de la derecha del panel
	ld bc,00080h		;4288
	ld a,051h		;428b   ; azul claro sobre negro
	call 00056h		;428d   ; BIOS FILVRM - Fills VRAM with value
	ld hl,054aeh		;4290   ; los signos y dos caracteres con el principio del primer sprite
	ld de,02158h		;4293   ; desde el caracter 0x2B
	ld bc,00028h		;4296   ; 40 bytes: cinco caracteres
	call 0005ch		;4299   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,05306h		;429c   ; los trozos del marco
	ld de,02480h		;429f   ; desde el caracter 0x90
	ld bc,00068h		;42a2
	call 0005ch		;42a5   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0536eh		;42a8   ; los de la derecha del panel
	ld de,02500h		;42ab   ; desde el caracter 0xA0
	ld bc,00080h		;42ae
	call 0005ch		;42b1   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,02180h		;42b4   ; las cifras que estan en 0x30
	ld de,0e600h		;42b7   ; pasan por la RAM
	ld bc,00050h		;42ba   ; diez
	call 00059h		;42bd   ; BIOS LDIRMV - Block transfers to memory from VRAM
	ld hl,0e600h		;42c0   ; 0xE600: los pasos del golpe en columnas
	ld de,02000h		;42c3   ; al caracter 0
	ld bc,00050h		;42c6
	call 0005ch		;42c9   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,02208h		;42cc   ; las letras A-Z que estan en 0x41
	ld de,0e600h		;42cf   ; 0xE600: los pasos del golpe en columnas
	ld bc,000d0h		;42d2   ; 26 letras
	call 00059h		;42d5   ; BIOS LDIRMV - Block transfers to memory from VRAM
	ld hl,0e600h		;42d8   ; 0xE600: los pasos del golpe en columnas
	ld de,02050h		;42db   ; al caracter 0x0A
	ld bc,000d0h		;42de
	call 0005ch		;42e1   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,02120h		;42e4   ; el caracter 0x24
	ld bc,00008h		;42e7
	xor a			;42ea   ; vacio: es el espacio de la partida
	call 00056h		;42eb   ; BIOS FILVRM - Fills VRAM with value
	ld hl,02128h		;42ee   ; y el 0x25
	ld a,0ffh		;42f1   ; lleno
	ld bc,00008h		;42f3
	call 00056h		;42f6   ; BIOS FILVRM - Fills VRAM with value
	ld hl,02958h		;42f9   ; los signos, desde el segundo tercio
	ld de,0e600h		;42fc   ; 0xE600: los pasos del golpe en columnas
	ld bc,00028h		;42ff
	call 00059h		;4302   ; BIOS LDIRMV - Block transfers to memory from VRAM
	ld hl,0e600h		;4305   ; 0xE600: los pasos del golpe en columnas
	ld de,02130h		;4308   ; al caracter 0x26
	ld bc,00028h		;430b
	call 0005ch		;430e   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,02000h		;4311   ; los 48 primeros caracteres
	ld de,0e600h		;4314   ; 0xE600: los pasos del golpe en columnas
	ld bc,00180h		;4317   ; 384 bytes
	call 00059h		;431a   ; BIOS LDIRMV - Block transfers to memory from VRAM
	ld hl,0e600h		;431d   ; 0xE600: los pasos del golpe en columnas
	ld de,02180h		;4320   ; otra vez desde el 0x30, para verlos en rojo
	ld bc,00180h		;4323
	call 0005ch		;4326   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0e600h		;4329   ; y otra
	ld de,02300h		;432c   ; desde el 0x60, sobre gris
	ld bc,00180h		;432f
	call 0005ch		;4332   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,053eeh		;4335   ; las seis filas del panel
	ld de,03c00h		;4338
	ld bc,000c0h		;433b   ; 192 casillas
	call 0005ch		;433e   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,054c6h		;4341   ; los siete tamanos de la bola
	ld de,01800h		;4344   ; sprites 0x00-0x1B
	ld bc,000e0h		;4347
	call 0005ch		;434a   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,055a6h		;434d   ; las sombras
	ld de,01940h		;4350   ; desde el 0x28
	ld bc,00080h		;4353
	call 0005ch		;4356   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,019c0h		;4359   ; del 0x38 al 0x43
	xor a			;435c   ; vacios: a esa altura no hay sombra
	ld bc,00060h		;435d
	call 00056h		;4360   ; BIOS FILVRM - Fills VRAM with value
	ld hl,05626h		;4363   ; la salpicadura y la bandera
	ld de,01a20h		;4366   ; desde el 0x44
	ld bc,00060h		;4369
	call 0005ch		;436c   ; BIOS LDIRVM - Block transfers to VRAM from memory
	jp partida		;436f   ; empieza la partida
menu_casilla:		; Da la vuelta a la opcion (0 es 3 y 4 es 1) y deja en HL la casilla de su marca
	ld hl,0e0a1h		;4372   ; 0xE0A1: lo elegido en el menu; luego, los bits fijos del estado
	ld a,(hl)			;4375
	and a			;4376
	jr nz,menu_arriba		;4377   ; no es 0
	ld a,003h		;4379   ; la ultima
	jr menu_opcion		;437b
menu_arriba:		; Por el otro lado
	cp 004h		;437d
	jr nz,menu_opcion		;437f
	ld a,001h		;4381   ; la primera
menu_opcion:		; La fila 8 mas dos por cada opcion
	ld (hl),a			;4383
	ld b,a			;4384
	ld hl,03d08h		;4385
	ld de,00040h		;4388   ; dos filas
menu_fila:		; Baja hasta la suya
	add hl,de			;438b
	djnz menu_fila		;438c
	ret			;438e
menu_borra:		; Quita la marca y deja en HL la opcion
	call menu_casilla		;438f
	ld a,020h		;4392   ; un espacio
	call 0004dh		;4394   ; BIOS WRTVRM - Writes data in VRAM
	ld hl,0e0a1h		;4397   ; 0xE0A1: lo elegido en el menu; luego, los bits fijos del estado
	ret			;439a

; ----------------------------------------------------------------------
; ===== EL CAMPO DESDE ARRIBA =====
; ----------------------------------------------------------------------
pinta_hoyo:		; Dibuja un hoyo con sus datos de RAM: contorno, salida, green, bunkers, agua, arboles y lo de fuera
	ld a,0b3h		;439b   ; amarillo claro y verde claro
	call pinta_campo		;439d
	call enciende_pantalla		;43a0   ; se ve como se dibuja
	call pinta_calle		;43a3   ; la calle
	call pinta_salida		;43a6   ; la salida
	call pinta_green		;43a9   ; el green
	call pinta_bunkers		;43ac   ; los bunkers
	call pinta_lagos		;43af   ; los lagos
	call lee_punto		;43b2   ; el pino
	push hl			;43b5
	ld a,0c0h		;43b6   ; verde oscuro
	ld (0e02fh),a		;43b8   ; 0xE02F: el color del dibujo que se esta pintando
	ld ix,045c7h		;43bb   ; su copa
	call pinta_dibujo		;43bf
	pop hl			;43c2
	ld (0e002h),hl		;43c3   ; en el mismo sitio
	ld a,060h		;43c6   ; rojo oscuro
	ld (0e02fh),a		;43c8   ; 0xE02F: el color del dibujo que se esta pintando
	ld ix,045a7h		;43cb   ; el tronco
	call pinta_dibujo		;43cf
	call pinta_arboles		;43d2   ; los demas arboles
	call pinta_fuera		;43d5   ; lo de fuera del campo
	ret			;43d8
pinta_calle:		; Copia el contorno a 0xE100, lo dibuja curvo y lo rellena
	ld bc,(0e053h)		;43d9   ; los datos del hoyo, detras de los metros
	ld de,0e100h		;43dd   ; los puntos del contorno
	xor a			;43e0
	ld hl,0e01fh		;43e1   ; contador de bytes
	ld (hl),a			;43e4
pinta_calle_copia:		; Hasta el 0xFF, que tambien cuenta
	ld a,(bc)			;43e5   ; un byte
	ld (de),a			;43e6
	inc (hl)			;43e7
	inc de			;43e8
	inc bc			;43e9
	cp 0ffh		;43ea   ; el final
	jr nz,pinta_calle_copia		;43ec
	push bc			;43ee
	srl (hl)		;43ef   ; dos bytes por punto
	inc (hl)			;43f1   ; y uno mas
	call curva		;43f2   ; la curva
	pop iy		;43f5   ; IY sigue por los datos
	call lee_punto		;43f7   ; desde donde se rellena
	call rellena		;43fa   ; la calle queda a cero: verde claro
	ret			;43fd
pinta_salida:		; La salida, y la bola en ella
	call lee_punto		;43fe
	ld (0e056h),hl		;4401   ; la bola empieza ahi
	ld a,020h		;4404   ; verde medio
	ld (0e02fh),a		;4406   ; 0xE02F: el color del dibujo que se esta pintando
	ld ix,04fe6h		;4409   ; su dibujo
	call pinta_dibujo		;440d
	ret			;4410
lee_punto:		; Dos bytes de IY, fila y columna, a HL y a 0xE002
	ld h,(iy+001h)		;4411   ; la columna
	ld l,(iy+000h)		;4414   ; la fila
	inc iy		;4417   ; dos bytes mas adelante
	inc iy		;4419
	ld (0e002h),hl		;441b   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	ret			;441e
pinta_green:		; El green, 32x16, del mismo verde medio que la salida
	call lee_punto		;441f
	ld (0e06bh),hl		;4422   ; el centro del green, de momento
	ld ix,04fa6h		;4425   ; el dibujo en dos mitades
	call pinta_dibujo		;4429   ; la izquierda
	call pinta_dibujo		;442c   ; la derecha
	ret			;442f
pinta_16:		; Un dibujo con el sitio en IY+1 e IY+2
	ld h,(iy+002h)		;4430
	ld l,(iy+001h)		;4433
	ld (0e002h),hl		;4436   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	call pinta_dibujo		;4439
	ret			;443c
pinta_bunkers:		; La lista de bunkers: tipo, fila y columna, hasta 0xFF
	ld a,(iy+000h)		;443d
	cp 0ffh		;4440   ; el final
	jr nz,L_4447		;4442
	inc iy		;4444
	ret			;4446
L_4447:
	ld b,a			;4447   ; el tipo, 1 a 4
	ld hl,04fc6h		;4448   ; 0x40 bytes antes del primero
	ld de,00040h		;444b   ; 64 bytes cada uno
bunker_busca:		; El dibujo de su tipo
	add hl,de			;444e
	djnz bunker_busca		;444f
	push hl			;4451   ; a IX
	pop ix		;4452
	push af			;4454
	ld a,0e0h		;4455   ; gris
	ld (0e02fh),a		;4457   ; 0xE02F: el color del dibujo que se esta pintando
	call pinta_16		;445a
	pop af			;445d
	bit 0,a		;445e   ; los tipos impares son anchos
	jr nz,bunker_mitad		;4460   ; la segunda mitad va a la derecha
	ld hl,0e003h		;4462   ; los pares son altos: vuelve 16 columnas
	ld a,(hl)			;4465
	sub 010h		;4466
	ld (hl),a			;4468
	dec hl			;4469   ; y baja 16 filas
	ld a,(hl)			;446a
	add a,010h		;446b
	ld (hl),a			;446d
bunker_mitad:		; La segunda mitad
	call pinta_dibujo		;446e
	inc iy		;4471   ; tres bytes por bunker
	inc iy		;4473
	inc iy		;4475
	jp pinta_bunkers		;4477   ; el siguiente
pinta_lagos:		; La lista de lagos, igual que la de bunkers
	ld a,(iy+000h)		;447a
	cp 0ffh		;447d   ; el final
	jr nz,L_4484		;447f
	inc iy		;4481
	ret			;4483
L_4484:
	ld b,a			;4484   ; el tipo, 1 a 4
	ld hl,05086h		;4485   ; 0x80 bytes antes del primero
	ld de,00080h		;4488   ; 128 bytes cada uno
lago_busca:		; El dibujo de su tipo
	add hl,de			;448b
	djnz lago_busca		;448c
	push hl			;448e
	pop ix		;448f
	ld a,040h		;4491   ; azul oscuro
	ld (0e02fh),a		;4493   ; 0xE02F: el color del dibujo que se esta pintando
	call pinta_16		;4496   ; arriba a la izquierda
	ld hl,0e003h		;4499   ; vuelve 16 columnas
	ld a,(hl)			;449c
	sub 010h		;449d
	ld (hl),a			;449f
	dec hl			;44a0   ; y baja 16 filas
	ld a,(hl)			;44a1
	add a,010h		;44a2
	ld (hl),a			;44a4
	call pinta_dibujo		;44a5   ; abajo a la izquierda
	ld hl,0e002h		;44a8   ; sube 16 filas
	ld a,(hl)			;44ab
	sub 010h		;44ac
	ld (hl),a			;44ae
	call pinta_dibujo		;44af   ; arriba a la derecha
	ld hl,0e003h		;44b2   ; vuelve 16 columnas
	ld a,(hl)			;44b5
	sub 010h		;44b6
	ld (hl),a			;44b8
	dec hl			;44b9   ; y baja 16 filas
	ld a,(hl)			;44ba
	add a,010h		;44bb
	ld (hl),a			;44bd
	call pinta_dibujo		;44be   ; abajo a la derecha
	inc iy		;44c1   ; tres bytes por lago
	inc iy		;44c3
	inc iy		;44c5
	jp pinta_lagos		;44c7   ; el siguiente
pinta_arboles:		; Los arboles: fila y columna, hasta 0xFF; al acabar, 0xE053 queda en el 0xFF 0xFE
	ld h,(iy+001h)		;44ca
	ld l,(iy+000h)		;44cd
	ld a,l			;44d0
	cp 0ffh		;44d1   ; el final
	jr nz,arbol		;44d3
	inc iy		;44d5   ; salta el 0xFF y el 0xFE
	inc iy		;44d7
	ld (0e053h),iy		;44d9   ; 0xE053: puntero a los datos del hoyo en RAM (0xF006)
	ret			;44dd
arbol:		; Un arbol: la copa y el tronco en el mismo sitio
	ld (0e002h),hl		;44de   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	push hl			;44e1
	ld ix,04587h		;44e2   ; la copa
	ld a,0c0h		;44e6   ; verde oscuro
	ld (0e02fh),a		;44e8   ; 0xE02F: el color del dibujo que se esta pintando
	call pinta_dibujo		;44eb
	pop hl			;44ee
	ld (0e002h),hl		;44ef   ; donde la copa
	ld a,060h		;44f2   ; rojo oscuro
	ld (0e02fh),a		;44f4   ; 0xE02F: el color del dibujo que se esta pintando
	call pinta_dibujo		;44f7   ; el tronco, que en la ROM va detras
	inc iy		;44fa   ; dos bytes por arbol
	inc iy		;44fc
	jr pinta_arboles		;44fe

; ----------------------------------------------------------------------
; ===== DIBUJAR PUNTO A PUNTO =====
; ----------------------------------------------------------------------
pinta_dibujo:		; 16x16 desde IX, por medias columnas, con el color de 0xE02F; un byte vacio no toca nada y donde ya hay algo se elige que color se queda
	ld b,002h		;4500   ; dos columnas de ocho puntos
dibujo_columna:		; 16 filas
	push bc			;4502
	ld b,010h		;4503   ; 16 bytes
dibujo_byte:		; Un byte del dibujo sobre lo que haya
	push bc			;4505
	call sitio_vram		;4506   ; su sitio en la VRAM
	call 0004ah		;4509   ; BIOS RDVRM - Reads the content of VRAM | lo que habia
	push af			;450c
	ld a,(ix+000h)		;450d   ; el dibujo
	and a			;4510
	jr nz,dibujo_mezcla		;4511   ; trae algo
	pop af			;4513   ; vacio: se deja como estaba
	jr dibujo_sigue		;4514
dibujo_mezcla:		; El patron nuevo entero, y el color segun lo que habia debajo
	call 0004dh		;4516   ; BIOS WRTVRM - Writes data in VRAM
	ld de,02000h		;4519   ; los colores estan 0x2000 por debajo
	and a			;451c
	sbc hl,de		;451d
	call 0004ah		;451f   ; BIOS RDVRM - Reads the content of VRAM | el color de antes
	push af			;4522
	and 00fh		;4523   ; el del fondo
	ld e,a			;4525
	pop af			;4526
	srl a		;4527   ; el de la tinta, a los cuatro bits bajos
	srl a		;4529
	srl a		;452b
	srl a		;452d
	ld d,a			;452f
	pop af			;4530   ; el patron de antes
	cp 0ffh		;4531   ; estaba lleno: fuera de la calle
	jr nz,dibujo_calle		;4533
	ld a,(0e02fh)		;4535   ; el color nuevo
	or d			;4538   ; sobre la tinta de antes
	jr dibujo_color		;4539
dibujo_calle:		; Estaba vacio: dentro de la calle
	and a			;453b
	jr nz,dibujo_borde		;453c
	ld a,(0e02fh)		;453e   ; el color nuevo
	or e			;4541   ; sobre el fondo de antes
	jr dibujo_color		;4542
dibujo_otra_columna:		; Un salto de vuelta: el `djnz` de abajo no llega
	jr dibujo_columna		;4544
dibujo_borde:		; Mezclado: manda el punto de la izquierda del dibujo nuevo y del viejo
	push af			;4546
	ld a,(ix+000h)		;4547
	bit 7,a		;454a   ; el punto de la izquierda del nuevo
	jr z,dibujo_borde_3		;454c
	pop af			;454e
	bit 7,a		;454f   ; y el del viejo
	jr nz,dibujo_borde_2		;4551
	ld a,(0e02fh)		;4553   ; 0xE02F: el color del dibujo que se esta pintando
	or d			;4556   ; sobre la tinta
	jr dibujo_color		;4557
dibujo_borde_2:		; Sobre el fondo
	ld a,(0e02fh)		;4559   ; 0xE02F: el color del dibujo que se esta pintando
	or e			;455c   ; el fondo de antes
	jr dibujo_color		;455d
dibujo_borde_3:		; El nuevo empieza vacio
	pop af			;455f
	bit 7,a		;4560
	jr nz,dibujo_borde_4		;4562
	ld a,(0e02fh)		;4564   ; 0xE02F: el color del dibujo que se esta pintando
	or e			;4567   ; sobre el fondo
	jr dibujo_color		;4568
dibujo_borde_4:		; Sobre la tinta
	ld a,(0e02fh)		;456a   ; 0xE02F: el color del dibujo que se esta pintando
	or d			;456d   ; la tinta de antes
dibujo_color:		; El color nuevo a su sitio
	call 0004dh		;456e   ; BIOS WRTVRM - Writes data in VRAM
dibujo_sigue:		; Una fila mas abajo
	inc ix		;4571
	ld hl,0e002h		;4573   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	inc (hl)			;4576
	pop bc			;4577
	djnz dibujo_byte		;4578
	ld a,(hl)			;457a   ; vuelve arriba
	sub 010h		;457b
	ld (hl),a			;457d
	inc hl			;457e
	ld a,(hl)			;457f   ; y ocho columnas a la derecha
	add a,008h		;4580
	ld (hl),a			;4582
	pop bc			;4583
	djnz dibujo_otra_columna		;4584   ; la otra media columna
	ret			;4586

; ----------------------------------------------------------------------
; DATOS dibujo_copa: La copa de un arbol, 16x16 (media columna de 16 bytes y
;   la otra media)
;   0x4587..0x45a7  (32 bytes)
DATA_dibujo_copa:
	defb 000h,001h,003h,007h,007h,00fh,00fh,01fh,01fh,03fh,03fh,01fh,00fh,000h,000h,000h	; 4587  .........??.....
	defb 080h,0c0h,0e0h,0f0h,0f0h,0f8h,0f8h,0fch,0fch,0feh,0feh,0fch,0f8h,000h,000h,000h	; 4597  ................

; ----------------------------------------------------------------------
; DATOS dibujo_tronco: El tronco, 16x16
;   0x45a7..0x45c7  (32 bytes)
DATA_dibujo_tronco:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,001h,003h	; 45a7  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,0c0h,0c0h,0e0h	; 45b7  ................

; ----------------------------------------------------------------------
; DATOS dibujo_pino: La copa del pino, 16x16
;   0x45c7..0x45e7  (32 bytes)
DATA_dibujo_pino:
	defb 000h,001h,003h,007h,00fh,01fh,00fh,003h,007h,00fh,01fh,03fh,00fh,000h,000h,000h	; 45c7  ...........?....
	defb 080h,0c0h,0e0h,0f0h,0f8h,0fch,0f8h,0e0h,0f0h,0f8h,0fch,0feh,0f8h,000h,000h,000h	; 45d7  ................

; ======================================================================
; CODIGO 0x45e7..0x4885  (670 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== DEL MAPA AL GREEN =====
; ----------------------------------------------------------------------
amplia_bola:		; La bola del mapa al green grande: ocho puntos por cada uno, contando desde el centro
	ld hl,(0e056h)		;45e7   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ld a,l			;45ea
	cp 0bfh		;45eb   ; la bola esta quitada: ha acabado
	ret z			;45ed
	ld de,00707h		;45ee   ; el centro de la bola
	add hl,de			;45f1
	ld (0e056h),hl		;45f2   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ld a,(0e057h)		;45f5   ; 0xE057: columna de la bola
	ld hl,0e07dh		;45f8   ; cuantas columnas la separan del centro
	sub (hl)			;45fb
	jr nc,amplia_derecha		;45fc   ; a la derecha
	neg		;45fe   ; hacia la izquierda, en positivo
	sla a		;4600   ; por ocho
	sla a		;4602
	sla a		;4604
	neg		;4606   ; y otra vez negativo
	jr amplia_columna		;4608
amplia_derecha:		; Por ocho
	sla a		;460a
	sla a		;460c
	sla a		;460e
amplia_columna:		; Desde el centro de la pantalla, la columna 0x70
	add a,070h		;4610
	push af			;4612
	call azar_16		;4613   ; y un poco al azar
	ld a,008h		;4616   ; de 0 a 7
	call divide		;4618
	pop bc			;461b
	add a,b			;461c
	ld (0e057h),a		;461d   ; 0xE057: columna de la bola
	ld a,(0e056h)		;4620   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ld hl,0e07ch		;4623   ; cuantas filas la separan
	sub (hl)			;4626
	jr nc,amplia_abajo		;4627   ; por debajo
	neg		;4629   ; hacia arriba
	sla a		;462b   ; por ocho
	sla a		;462d
	sla a		;462f
	neg		;4631   ; y otra vez negativo
	jr amplia_fila		;4633
amplia_abajo:		; Por ocho
	sla a		;4635
	sla a		;4637
	sla a		;4639
amplia_fila:		; Desde la fila 0x6F
	add a,06fh		;463b
	ld (0e056h),a		;463d   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ret			;4640

; ----------------------------------------------------------------------
; ===== PUNTOS, DIVISION Y LINEAS =====
; ----------------------------------------------------------------------
sitio_vram:		; De fila y columna (0xE002) a la direccion de los patrones (0xE004) y el bit (0xE006)
	ld de,(0e002h)		;4641   ; E la fila, D la columna
	ld a,d			;4645
	and 0f8h		;4646   ; la columna sin el bit: el byte de su caracter
	ld hl,02000h		;4648   ; los patrones
	ld c,a			;464b
	ld a,e			;464c
	and 007h		;464d   ; mas la linea dentro del caracter
	add a,c			;464f
	ld l,a			;4650
	ld b,003h		;4651   ; la fila entre ocho
sitio_fila:		; Tres veces
	srl e		;4653
	djnz sitio_fila		;4655
	ld b,e			;4657   ; 256 bytes por fila de caracteres
	ld c,000h		;4658
	add hl,bc			;465a
	ld (0e004h),hl		;465b   ; 0xE004: donde cae ese punto en los patrones de la VRAM
	ld a,d			;465e
	and 007h		;465f   ; el bit dentro del byte
	ld (0e006h),a		;4661   ; 0xE006: el bit dentro del byte: columna y 7
	ret			;4664
enciende_punto:		; Pone a 1 un punto; no la llama nadie: el juego dibuja apagando
	ld a,(0e006h)		;4665   ; el bit
	inc a			;4668
	ld b,a			;4669
	ld c,000h		;466a
	scf			;466c   ; el uno entra por el acarreo
enciende_gira:		; Hasta su sitio
	rr c		;466d
	djnz enciende_gira		;466f
	ld hl,(0e004h)		;4671   ; 0xE004: donde cae ese punto en los patrones de la VRAM
	call 0004ah		;4674   ; BIOS RDVRM - Reads the content of VRAM | lo que habia
	or c			;4677   ; y el punto
	call 0004dh		;4678   ; BIOS WRTVRM - Writes data in VRAM
	ret			;467b
apaga_punto:		; Pone a 0 el punto de 0xE002: asi se dibujan todas las lineas
	ld a,(0e006h)		;467c   ; 0xE006: el bit dentro del byte: columna y 7
	inc a			;467f
	ld b,a			;4680
	ld c,0ffh		;4681   ; todo unos
	and a			;4683   ; y un cero por el acarreo
apaga_gira:		; El cero hasta su sitio
	rr c		;4684
	djnz apaga_gira		;4686
	ld hl,(0e004h)		;4688   ; 0xE004: donde cae ese punto en los patrones de la VRAM
	call 0004ah		;468b   ; BIOS RDVRM - Reads the content of VRAM | lo que habia
	and c			;468e   ; menos el punto
	call 0004dh		;468f   ; BIOS WRTVRM - Writes data in VRAM
	ret			;4692
divide:		; HL entre A: el cociente en HL y el resto en A
	push bc			;4693
	ld c,a			;4694   ; el divisor
	xor a			;4695
	ld b,010h		;4696   ; 16 bits
divide_bit:		; Un bit
	add hl,hl			;4698
	rla			;4699   ; al resto
	jr c,divide_uno		;469a   ; se sale de ocho bits
	cp c			;469c   ; no cabe
	jr c,divide_sigue		;469d
	sub c			;469f   ; cabe: se resta
divide_uno:		; Un 1 en el cociente
	inc hl			;46a0
divide_sigue:		; El bit siguiente
	djnz divide_bit		;46a1
	pop bc			;46a3
	ret			;46a4
linea:		; Una linea del punto 0xE010 al 0xE012, apagando puntos
	xor a			;46a5
	ld (0e019h),a		;46a6   ; 0xE019: 1 si la linea es una diagonal justa
	ld hl,(0e010h)		;46a9   ; un extremo
	ld de,(0e012h)		;46ac   ; el otro
	push hl			;46b0   ; se guardan: al final vuelven a su sitio
	push de			;46b1
	ld a,d			;46b2   ; columnas de diferencia
	sub h			;46b3
	jr c,linea_columnas		;46b4   ; ya van de izquierda a derecha
	ex de,hl			;46b6   ; si no, se cambian los extremos
	ld (0e012h),de		;46b7   ; 0xE012: el otro extremo de la linea (fila y columna)
	neg		;46bb   ; dos veces negado: queda como estaba
linea_columnas:		; En positivo
	neg		;46bd
	ld (0e01ah),a		;46bf   ; 0xE01A: columnas de la linea
	ld a,e			;46c2   ; filas de diferencia
	sub l			;46c3
	jr c,linea_baja		;46c4   ; hacia arriba o hacia abajo
	ld (0e01bh),a		;46c6   ; 0xE01B: filas de la linea
	ld a,0ffh		;46c9   ; hacia arriba
	jr linea_sentido		;46cb
linea_baja:		; Hacia abajo
	neg		;46cd
	ld (0e01bh),a		;46cf   ; 0xE01B: filas de la linea
	ld a,001h		;46d2   ; el sentido
linea_sentido:		; Cual de las dos distancias es la larga
	ld (0e064h),a		;46d4   ; 0xE064: -1, 0 o 1: hacia donde va en filas (en las lineas, el sentido)
	ld a,(0e01ah)		;46d7   ; 0xE01A: columnas de la linea
	ld hl,0e01bh		;46da   ; 0xE01B: filas de la linea
	cp (hl)			;46dd
	jr nz,linea_larga		;46de
	ld a,001h		;46e0   ; iguales: en diagonal
	ld (0e019h),a		;46e2   ; 0xE019: 1 si la linea es una diagonal justa
linea_larga:		; Se avanza por el eje largo
	jr nc,linea_por_columnas		;46e5
	ld a,001h		;46e7   ; por filas
	ld (0e017h),a		;46e9   ; 0xE017: 1 si la linea va mas en columnas que en filas
	ld a,(0e013h)		;46ec   ; empieza en la columna del extremo
	ld (0e015h),a		;46ef   ; 0xE015: coordenada que avanza a fracciones, parte alta
	ld a,(0e01ah)		;46f2   ; las columnas, a repartir
	ld h,a			;46f5
	ld a,(0e01bh)		;46f6   ; entre las filas
	push af			;46f9   ; los pasos
	call divide		;46fa   ; columnas * 256 / filas
	ld a,l			;46fd
	ld (0e018h),a		;46fe   ; 0xE018: lo que se suma en cada paso, en 256avos
	ld a,(0e01ah)		;4701   ; si no hay columnas
	and a			;4704
	jr nz,linea_pinta		;4705
	xor a			;4707   ; no se mueve
	ld (0e018h),a		;4708   ; 0xE018: lo que se suma en cada paso, en 256avos
	jr linea_pinta		;470b
linea_por_columnas:		; Por columnas
	xor a			;470d
	ld (0e017h),a		;470e   ; 0xE017: 1 si la linea va mas en columnas que en filas
	ld a,(0e012h)		;4711   ; empieza en la fila del extremo
	ld (0e015h),a		;4714   ; 0xE015: coordenada que avanza a fracciones, parte alta
	ld a,(0e01bh)		;4717   ; las filas, a repartir
	ld h,a			;471a
	ld a,(0e01ah)		;471b   ; entre las columnas
	push af			;471e
	call divide		;471f   ; filas * 256 / columnas
	ld a,l			;4722
	ld (0e018h),a		;4723   ; 0xE018: lo que se suma en cada paso, en 256avos
	ld a,(0e01bh)		;4726   ; 0xE01B: filas de la linea
	and a			;4729   ; si no hay filas
	jr nz,linea_pinta		;472a
	xor a			;472c   ; no se mueve
	ld (0e018h),a		;472d   ; 0xE018: lo que se suma en cada paso, en 256avos
linea_pinta:		; Los puntos
	pop bc			;4730
	ld a,b			;4731
	and a			;4732
	jr z,linea_fin		;4733   ; es un solo punto
	ld a,080h		;4735   ; medio punto, para redondear
	ld (0e014h),a		;4737   ; 0xE014: coordenada que avanza a fracciones, parte baja
	ld hl,(0e012h)		;473a   ; 0xE012: el otro extremo de la linea (fila y columna)
	ld (0e002h),hl		;473d   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	inc b			;4740   ; uno mas que pasos
linea_punto:		; Un punto y al siguiente
	push bc			;4741
	call sitio_vram		;4742
	call apaga_punto		;4745
	ld a,(0e017h)		;4748   ; 0xE017: 1 si la linea va mas en columnas que en filas
	and a			;474b
	jr z,linea_punto_columna		;474c   ; el eje largo son las columnas
	ld a,(0e002h)		;474e   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	ld hl,0e064h		;4751   ; 0xE064: -1, 0 o 1: hacia donde va en filas (en las lineas, el sentido)
	add a,(hl)			;4754   ; una fila mas o menos
	ld (0e002h),a		;4755   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	ld hl,(0e014h)		;4758   ; 0xE014: coordenada que avanza a fracciones, parte baja
	ld de,(0e018h)		;475b   ; 0xE018: lo que se suma en cada paso, en 256avos
	add hl,de			;475f   ; y la fraccion de columna
	ld (0e014h),hl		;4760   ; 0xE014: coordenada que avanza a fracciones, parte baja
	ld a,h			;4763   ; la parte entera
	ld (0e003h),a		;4764   ; 0xE003: columna del punto
	jr linea_sigue		;4767
linea_punto_columna:		; Una columna mas
	ld hl,0e003h		;4769   ; 0xE003: columna del punto
	inc (hl)			;476c
	ld a,(0e064h)		;476d   ; 0xE064: -1, 0 o 1: hacia donde va en filas (en las lineas, el sentido)
	ld hl,(0e014h)		;4770   ; 0xE014: coordenada que avanza a fracciones, parte baja
	ld de,(0e018h)		;4773   ; 0xE018: lo que se suma en cada paso, en 256avos
	cp 001h		;4777   ; baja
	jr nz,linea_sube		;4779
	add hl,de			;477b   ; suma
	jr linea_fila		;477c
linea_sube:		; Resta
	and a			;477e
	sbc hl,de		;477f
linea_fila:		; La parte entera es la fila
	ld (0e014h),hl		;4781   ; 0xE014: coordenada que avanza a fracciones, parte baja
	ld a,h			;4784
	ld (0e002h),a		;4785   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
linea_sigue:		; Otro punto
	pop bc			;4788
	djnz linea_punto		;4789
linea_fin:		; Los extremos, como estaban
	pop de			;478b
	pop hl			;478c
	ld (0e010h),hl		;478d   ; 0xE010: un extremo de la linea (fila y columna)
	ld (0e012h),de		;4790   ; 0xE012: el otro extremo de la linea (fila y columna)
	ret			;4794
pinta_hexadecimal:		; El byte A en dos cifras a partir de la casilla HL; no la llama nadie
	push af			;4795
	and 0f0h		;4796   ; la cifra alta
	rra			;4798
	rra			;4799
	rra			;479a
	rra			;479b
	call 0004dh		;479c   ; BIOS WRTVRM - Writes data in VRAM
	pop af			;479f   ; y la baja
	and 00fh		;47a0
	inc hl			;47a2   ; la casilla siguiente
	call 0004dh		;47a3   ; BIOS WRTVRM - Writes data in VRAM
	ret			;47a6
azar_16:		; Un numero al azar de 16 bits en HL: dos de 0x47B1
	call azar		;47a7
	push af			;47aa   ; el alto
	call azar		;47ab
	pop hl			;47ae
	ld l,a			;47af
	ret			;47b0
azar:		; Un numero al azar en A; con cada lectura de los mandos se gasta otro
	ld hl,(0e000h)		;47b1   ; 0xE000: azar 1 (n = 5n + 1)
	ld a,l			;47b4   ; la primera: por 5 y mas 1
	add a,a			;47b5
	add a,a			;47b6
	add a,l			;47b7
	inc a			;47b8
	ld l,a			;47b9
	ld a,h			;47ba   ; la segunda: por 2
	add a,a			;47bb
	bit 5,a		;47bc   ; el bit 5 y el que sale por arriba
	jr c,azar_acarreo		;47be   ; los dos
	jr z,azar_uno		;47c0   ; ninguno
	jr azar_guarda		;47c2   ; uno solo: entra un 0
azar_acarreo:		; Salio un 1
	jr z,azar_guarda		;47c4
azar_uno:		; Iguales: entra un 1
	inc a			;47c6
azar_guarda:		; Se guardan las dos
	ld h,a			;47c7
	ld (0e000h),hl		;47c8   ; 0xE000: azar 1 (n = 5n + 1)
	add a,l			;47cb   ; y el numero es la suma
	ret			;47cc

; ----------------------------------------------------------------------
; ===== EL TITULO =====
; ----------------------------------------------------------------------
pinta_titulo:		; La pantalla del titulo: textos, colores y las letras MINI GOLF dibujadas con lineas
	call borra_seis_filas		;47cd   ; arriba, en blanco
	ld a,0f0h		;47d0   ; blanco sobre negro
	call pinta_cielo		;47d2
	call pinta_campo		;47d5   ; y lo de abajo igual, con todos los puntos encendidos: queda en blanco
	ld hl,03e00h		;47d8   ; el tercio de abajo
	ld bc,00100h		;47db
	ld a,020h		;47de   ; a espacios
	call 00056h		;47e0   ; BIOS FILVRM - Fills VRAM with value
	ld hl,02000h		;47e3   ; los patrones del primer tercio
	ld de,03000h		;47e6   ; al tercero
	ld bc,00800h		;47e9   ; 2.048 bytes
titulo_copia:		; Uno a uno, de VRAM a VRAM
	call 0004ah		;47ec   ; BIOS RDVRM - Reads the content of VRAM
	ex de,hl			;47ef
	call 0004dh		;47f0   ; BIOS WRTVRM - Writes data in VRAM
	ex de,hl			;47f3
	inc hl			;47f4
	inc de			;47f5
	dec bc			;47f6
	ld a,b			;47f7   ; queda alguno
	or c			;47f8
	jr nz,titulo_copia		;47f9
	ld hl,03c4bh		;47fb   ; el logotipo de namcot, en la fila 2
	ld ix,04885h		;47fe
	call pinta_texto		;4802
	ld hl,03c8bh		;4805   ; PRESENTS, en la fila 4
	call pinta_texto		;4808
	ld hl,03e27h		;480b   ; (C) 1985 NAMCO LTD., en la 17
	call pinta_texto		;480e
	ld hl,03e66h		;4811   ; ALL RIGHTS RESERVED, en la 19
	call pinta_texto		;4814
	ld hl,03ec8h		;4817   ; PUSH SPACE KEY, en la 22
	call pinta_push		;481a
	ld de,048cch		;481d   ; los colores, por franjas
titulo_colores:		; Pagina, cuantas y color
	ld a,(de)			;4820
	and a			;4821
	jr z,titulo_logotipo		;4822   ; el final
	ld h,a			;4824   ; desde el principio de la pagina
	ld l,000h		;4825
	inc de			;4827
	ld a,(de)			;4828
	ld b,a			;4829   ; B paginas de 256 bytes
	ld c,000h		;482a
	inc de			;482c
	ld a,(de)			;482d
	inc de			;482e
	call 00056h		;482f   ; BIOS FILVRM - Fills VRAM with value
	jr titulo_colores		;4832
titulo_logotipo:		; El logotipo de namcot en rojo en el primer tercio y en el tercero
	ld hl,00110h		;4834
	ld bc,00040h		;4837   ; ocho caracteres
	ld a,081h		;483a   ; rojo sobre negro
	call 00056h		;483c   ; BIOS FILVRM - Fills VRAM with value
	ld hl,01110h		;483f
	ld bc,00040h		;4842
	ld a,081h		;4845
	call 00056h		;4847   ; BIOS FILVRM - Fills VRAM with value
	call enciende_pantalla		;484a   ; se enciende: las letras se ven dibujarse
	ld ix,048edh		;484d   ; los trazos
titulo_trazo:		; Empieza un trazo
	call lee_par		;4851
	ld (0e012h),hl		;4854   ; el primer punto
titulo_punto:		; Al punto siguiente
	inc ix		;4857
	inc ix		;4859
	call lee_par		;485b
	ld (0e010h),hl		;485e   ; 0xE010: un extremo de la linea (fila y columna)
	ld a,l			;4861
	and a			;4862   ; un 0 levanta el lapiz
	jr nz,titulo_linea		;4863
	inc ix		;4865   ; salta el 0
	jr titulo_trazo		;4867
titulo_linea:		; Una linea, si no es el final
	inc a			;4869
	jr z,titulo_rellenos		;486a   ; el 0xFF
	call linea		;486c
	jr titulo_trazo		;486f   ; el punto de llegada es el de salida del siguiente
titulo_rellenos:		; Las cuatro letras cerradas se rellenan
	inc ix		;4871
titulo_relleno:		; Desde un punto de dentro
	call lee_par		;4873
	ld a,l			;4876
	and a			;4877   ; el 0 es el final
	ret z			;4878
	ld (0e002h),hl		;4879   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	inc ix		;487c
	inc ix		;487e
	call rellena		;4880   ; rellena
	jr titulo_relleno		;4883

; ----------------------------------------------------------------------
; DATOS textos_titulo: El logotipo de namcot (ocho caracteres), "PRESENTS",
;   "(C) 1985 NAMCO LTD." y "ALL RIGHTS RESERVED"; la "J" se ve como un punto
;   y la "!" como el (C)
;   0x4885..0x48bd  (56 bytes)
DATA_textos_titulo:
	defb 022h,023h,024h,025h,026h,027h,028h,029h,07ah	; 4885  "#$%&'()z
	defb 050h,052h,045h,053h,045h,04eh,054h,053h,07ah	; 488e  PRESENTSz
	defb 021h,020h,031h,039h,038h,035h,020h,04eh,041h,04dh,043h,04fh,020h,04ch,054h,044h,04ah,07ah,041h,04ch	; 4897  ! 1985 NAMCO LTDJzAL
	defb 04ch,020h,052h,049h,047h,048h,054h,053h,020h,052h,045h,053h,045h,052h,056h,045h,044h,07ah	; 48ab  L RIGHTS RESERVEDz

; ----------------------------------------------------------------------
; DATOS texto_push: "PUSH SPACE KEY"
;   0x48bd..0x48cc  (15 bytes)
DATA_texto_push:
	defb 050h,055h,053h,048h,020h,053h,050h,041h,043h,045h,020h,04bh,045h,059h,07ah	; 48bd  PUSH SPACE KEYz

; ----------------------------------------------------------------------
; DATOS colores_titulo: Los colores del titulo (0x481D): pagina de la VRAM,
;   cuantas paginas y el color; acaba en 0
;   0x48cc..0x48e2  (22 bytes)
DATA_colores_titulo:
	defb 006h,001h,016h	; 48cc
	defb 007h,002h,046h	; 48cf
	defb 009h,001h,056h	; 48d2
	defb 00ah,001h,051h	; 48d5
	defb 00bh,002h,071h	; 48d8
	defb 00dh,002h,0f1h	; 48db
	defb 00fh,001h,011h	; 48de
	defb 000h	; 48e1

; ----------------------------------------------------------------------
; DATOS colores_sobra: Tres bytes detras del final de la lista: 0x06, 0x21, 0;
;   no los lee nadie
;   0x48e2..0x48e5  (3 bytes)
DATA_colores_sobra:
	defb 006h,021h,000h	; 48e2

; ======================================================================
; CODIGO 0x48e5..0x48ed  (8 bytes)
; ======================================================================


pinta_push:		; PUSH SPACE KEY en la casilla HL
	ld ix,048bdh		;48e5
	call pinta_texto		;48e9
	ret			;48ec

; ----------------------------------------------------------------------
; DATOS trazos_titulo: Las letras grandes MINI GOLF del titulo como dibujos de
;   lineas: puntos (fila, columna); un 0 levanta el lapiz y 0xFF acaba
;   0x48ed..0x49c8  (219 bytes)
DATA_trazos_titulo:
	defb 058h,038h,055h,039h,054h,03ah,053h,03dh,053h,05ah,054h,05dh,055h,05eh,058h,05fh	; 48ed  X8U9T:S=SZT]U^X_
	defb 05ch,05fh,05ch,055h,059h,055h,059h,042h,05ch,03fh,067h,03fh,06ah,042h,06ah,055h	; 48fd  \_\UYUYB\?g?jBjU
	defb 067h,058h,064h,058h,064h,04ch,05fh,04ch,05fh,05fh,06bh,05fh,06eh,05eh,06fh,05dh	; 490d  gXdXdL_L__k_n^o]
	defb 070h,05ah,070h,03ch,06fh,03ah,06eh,039h,06bh,038h,058h,038h,000h,058h,065h,055h	; 491d  pZp<o:n9k8X8.XeU
	defb 066h,054h,067h,053h,06ah,053h,087h,054h,089h,055h,08ah,058h,08ch,06bh,08ch,06eh	; 492d  fTgSjS.T.U.X.k.n
	defb 08bh,06fh,08ah,070h,087h,070h,06ah,06fh,067h,06eh,066h,06bh,065h,058h,065h,000h	; 493d  .o.p.pjognfkeXe.
	defb 05ch,06ch,059h,06fh,059h,082h,05ch,085h,067h,085h,06ah,082h,06ah,06fh,067h,06ch	; 494d  \lYoY.\.g.j.jogl
	defb 05ch,06ch,000h,053h,092h,053h,099h,06ah,099h,06ah,0b6h,070h,0b6h,070h,092h,053h	; 495d  \l.S.S.j.j.p.p.S
	defb 092h,000h,053h,0bch,053h,0d9h,059h,0d9h,059h,0c3h,05fh,0c3h,05fh,0d7h,065h,0d7h	; 496d  ..S.S.Y.Y._._.e.
	defb 065h,0c3h,070h,0c3h,070h,0bch,053h,0bch,000h,03fh,02fh,04eh,020h,04eh,024h,046h	; 497d  e.p.p.S..?/N N$F
	defb 02ch,04eh,02ch,046h,034h,04eh,034h,04eh,037h,03fh,037h,047h,02fh,03fh,02fh,000h	; 498d  ,N,F4N4N7?7G/?/.
	defb 03fh,03eh,04eh,03eh,04eh,041h,03fh,041h,03fh,03eh,000h,03fh,048h,04eh,048h,04eh	; 499d  ?>N>NA?A?>.?HNHN
	defb 04bh,046h,04bh,04eh,053h,04eh,056h,03fh,056h,03fh,053h,049h,053h,03fh,048h,000h	; 49ad  KFKNSNV?V?SIS?H.
	defb 03fh,05dh,04eh,05dh,04eh,060h,03fh,060h,03fh,05dh,0ffh	; 49bd  ?]N]N`?`?].

; ----------------------------------------------------------------------
; DATOS rellenos_titulo: Desde donde se rellena cada letra cerrada, cuatro
;   puntos (fila, columna); acaba en 0
;   0x49c8..0x49d1  (9 bytes)
DATA_rellenos_titulo:
	defb 041h,02eh	; 49c8
	defb 040h,03fh	; 49ca
	defb 042h,049h	; 49cc
	defb 040h,05eh	; 49ce
	defb 000h	; 49d0

; ======================================================================
; CODIGO 0x49d1..0x4e26  (1109 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== CONTORNOS CURVOS =====
; ----------------------------------------------------------------------
curva:		; Une los puntos de 0xE100 con curvas: cada trozo va del punto medio de un lado al del siguiente, doblando hacia el vertice
	ld ix,0e100h		;49d1   ; la lista de puntos
	ld a,(0e01fh)		;49d5   ; 0xE01F: contador: los puntos del contorno, o los pasos hasta el siguiente frenazo en el green
	sub 002h		;49d8   ; el contorno cerrado: dos trozos menos que puntos
	ld b,a			;49da
curva_trozo:		; Un trozo: tres puntos seguidos
	push bc			;49db
	ld h,(ix+003h)		;49dc   ; el segundo punto
	ld l,(ix+002h)		;49df
	ld (0e046h),hl		;49e2   ; 0xE046: punto 2 del trozo (fila, columna)
	ld h,(ix+001h)		;49e5   ; el primero
	ld l,(ix+000h)		;49e8
	ld (0e042h),hl		;49eb   ; 0xE042: punto 1 del trozo de contorno (fila, columna)
	ld h,(ix+005h)		;49ee   ; el tercero
	ld l,(ix+004h)		;49f1
	ld (0e044h),hl		;49f4   ; 0xE044: punto 3 del trozo (fila, columna)
	ld a,b			;49f7
	cp 001h		;49f8   ; el ultimo trozo
	jr nz,curva_medios		;49fa
	ld ix,0e100h		;49fc   ; su tercer punto es el segundo de la lista
	ld h,(ix+003h)		;4a00
	ld l,(ix+002h)		;4a03
	ld (0e044h),hl		;4a06   ; 0xE044: punto 3 del trozo (fila, columna)
curva_medios:		; Los puntos medios de los dos lados
	ld hl,(0e047h)		;4a09   ; 0xE047: columna del punto 2
	ld h,000h		;4a0c   ; sin la otra coordenada
	ld de,(0e043h)		;4a0e   ; 0xE043: columna del punto 1
	ld d,000h		;4a12
	and a			;4a14
	sbc hl,de		;4a15   ; columna 2 menos columna 1
	srl h		;4a17   ; la mitad
	rr l		;4a19
	ld a,(0e043h)		;4a1b   ; 0xE043: columna del punto 1
	add a,l			;4a1e   ; mas la columna 1
	ld (0e049h),a		;4a1f   ; 0xE049: columna del punto medio entre el 1 y el 2
	ld hl,(0e046h)		;4a22   ; 0xE046: punto 2 del trozo (fila, columna)
	ld h,000h		;4a25
	ld de,(0e042h)		;4a27   ; 0xE042: punto 1 del trozo de contorno (fila, columna)
	ld d,000h		;4a2b
	and a			;4a2d
	sbc hl,de		;4a2e   ; fila 2 menos fila 1
	srl h		;4a30   ; la mitad
	rr l		;4a32
	ld a,(0e042h)		;4a34   ; 0xE042: punto 1 del trozo de contorno (fila, columna)
	add a,l			;4a37   ; mas la fila 1
	ld (0e048h),a		;4a38   ; 0xE048: fila del punto medio entre el 1 y el 2
	ld hl,(0e045h)		;4a3b   ; 0xE045: columna del punto 3
	ld h,000h		;4a3e
	ld de,(0e047h)		;4a40   ; 0xE047: columna del punto 2
	ld d,000h		;4a44
	and a			;4a46
	sbc hl,de		;4a47   ; columna 3 menos columna 2
	srl h		;4a49   ; la mitad
	rr l		;4a4b
	ld a,(0e047h)		;4a4d   ; 0xE047: columna del punto 2
	add a,l			;4a50   ; mas la columna 2
	ld (0e04bh),a		;4a51   ; 0xE04B: columna del punto medio entre el 2 y el 3
	ld hl,(0e044h)		;4a54   ; 0xE044: punto 3 del trozo (fila, columna)
	ld h,000h		;4a57
	ld de,(0e046h)		;4a59   ; 0xE046: punto 2 del trozo (fila, columna)
	ld d,000h		;4a5d
	and a			;4a5f
	sbc hl,de		;4a60   ; fila 3 menos fila 2
	srl h		;4a62   ; la mitad
	rr l		;4a64
	ld a,(0e046h)		;4a66   ; 0xE046: punto 2 del trozo (fila, columna)
	add a,l			;4a69   ; mas la fila 2
	ld (0e04ah),a		;4a6a   ; 0xE04A: fila del punto medio entre el 2 y el 3
	ld hl,(0e04bh)		;4a6d   ; la segunda diferencia: medio 1 + medio 2 - 2 * vertice
	ld h,000h		;4a70
	ld de,(0e049h)		;4a72   ; 0xE049: columna del punto medio entre el 1 y el 2
	ld d,000h		;4a76
	ld bc,(0e047h)		;4a78   ; 0xE047: columna del punto 2
	ld b,000h		;4a7c
	add hl,de			;4a7e   ; los dos medios
	sbc hl,bc		;4a7f   ; menos el vertice
	and a			;4a81
	sbc hl,bc		;4a82   ; dos veces
	ld (0e03ah),hl		;4a84   ; 0xE03A: segunda diferencia de la curva en columnas
	ld hl,(0e04ah)		;4a87   ; 0xE04A: fila del punto medio entre el 2 y el 3
	ld h,000h		;4a8a
	ld de,(0e048h)		;4a8c   ; 0xE048: fila del punto medio entre el 1 y el 2
	ld d,000h		;4a90
	ld bc,(0e046h)		;4a92   ; 0xE046: punto 2 del trozo (fila, columna)
	ld b,000h		;4a96
	add hl,de			;4a98   ; lo mismo con las filas
	sbc hl,bc		;4a99
	and a			;4a9b
	sbc hl,bc		;4a9c
	ld (0e03eh),hl		;4a9e   ; 0xE03E: segunda diferencia de la curva en filas
	ld a,(0e047h)		;4aa1   ; 0xE047: columna del punto 2
	ld h,000h		;4aa4
	ld l,a			;4aa6
	ld a,(0e049h)		;4aa7   ; 0xE049: columna del punto medio entre el 1 y el 2
	ld d,000h		;4aaa
	ld e,a			;4aac
	and a			;4aad
	sbc hl,de		;4aae   ; la primera: vertice menos medio 1
	call por_32		;4ab0   ; por 256 y entre 8
	ld (0e03ch),hl		;4ab3   ; 0xE03C: primera diferencia de la curva en columnas
	ld a,(0e046h)		;4ab6   ; 0xE046: punto 2 del trozo (fila, columna)
	ld h,000h		;4ab9
	ld l,a			;4abb
	ld a,(0e048h)		;4abc   ; 0xE048: fila del punto medio entre el 1 y el 2
	ld d,000h		;4abf
	ld e,a			;4ac1
	and a			;4ac2
	sbc hl,de		;4ac3   ; y en filas
	call por_32		;4ac5   ; por 256 y entre 8
	ld (0e040h),hl		;4ac8   ; 0xE040: primera diferencia de la curva en filas
	ld a,(0e049h)		;4acb   ; empieza en el primer medio
	ld (0e037h),a		;4ace   ; 0xE037: columna de la curva
	ld a,(0e048h)		;4ad1   ; 0xE048: fila del punto medio entre el 1 y el 2
	ld (0e039h),a		;4ad4   ; 0xE039: fila de la curva
	xor a			;4ad7   ; sin fraccion
	ld (0e036h),a		;4ad8   ; 0xE036: fila o columna de la curva, en 256avos
	ld (0e038h),a		;4adb   ; 0xE038: fila de la curva, en 256avos
	ld b,010h		;4ade   ; 16 lineas rectas por trozo
curva_paso:		; Una linea corta hasta el punto siguiente
	push bc			;4ae0
	ld a,(0e037h)		;4ae1   ; de donde estaba
	ld (0e013h),a		;4ae4   ; 0xE013: columna del otro extremo
	ld a,(0e039h)		;4ae7   ; 0xE039: fila de la curva
	ld (0e012h),a		;4aea   ; 0xE012: el otro extremo de la linea (fila y columna)
	ld a,011h		;4aed   ; 1, 3, 5... 31 veces la segunda diferencia: asi crece con el cuadrado
	sub b			;4aef
	sla a		;4af0   ; el doble
	dec a			;4af2   ; menos uno
	ld b,a			;4af3
	push bc			;4af4
	ld hl,(0e036h)		;4af5   ; 0xE036: fila o columna de la curva, en 256avos
	ld de,(0e03ah)		;4af8   ; 0xE03A: segunda diferencia de la curva en columnas
curva_columna:		; Lo que toca en este paso
	add hl,de			;4afc
	djnz curva_columna		;4afd
	ld de,(0e03ch)		;4aff   ; 0xE03C: primera diferencia de la curva en columnas
	add hl,de			;4b03   ; mas la primera
	ld (0e036h),hl		;4b04   ; 0xE036: fila o columna de la curva, en 256avos
	pop bc			;4b07   ; las mismas veces
	ld hl,(0e038h)		;4b08   ; 0xE038: fila de la curva, en 256avos
	ld de,(0e03eh)		;4b0b   ; 0xE03E: segunda diferencia de la curva en filas
curva_fila:		; En filas
	add hl,de			;4b0f
	djnz curva_fila		;4b10
	ld de,(0e040h)		;4b12   ; 0xE040: primera diferencia de la curva en filas
	add hl,de			;4b16   ; mas la primera
	ld (0e038h),hl		;4b17   ; 0xE038: fila de la curva, en 256avos
	ld a,(0e037h)		;4b1a   ; adonde llega
	ld (0e011h),a		;4b1d   ; 0xE011: columna de ese extremo
	ld a,(0e039h)		;4b20   ; 0xE039: fila de la curva
	ld (0e010h),a		;4b23   ; 0xE010: un extremo de la linea (fila y columna)
	call linea		;4b26   ; la linea
	pop bc			;4b29
	djnz curva_paso		;4b2a   ; las 16
	pop bc			;4b2c
	inc ix		;4b2d   ; el punto siguiente es el primero del otro trozo
	inc ix		;4b2f
	dec b			;4b31
	jp nz,curva_trozo		;4b32   ; otro trozo
	ret			;4b35
por_32:		; HL por 32: por 256 y entre 8, con signo
	ld b,003h		;4b36   ; tres veces entre dos
	xor a			;4b38
por_32_bit:		; Los bits que salen van a A
	sra h		;4b39
	rr l		;4b3b
	rra			;4b3d
	djnz por_32_bit		;4b3e
	ld h,l			;4b40   ; y por 256
	ld l,a			;4b41
	ret			;4b42

; ----------------------------------------------------------------------
; ===== LO DE FUERA DEL CAMPO =====
; ----------------------------------------------------------------------
pinta_fuera:		; Dibuja una segunda curva a unos puntos de la calle; lo que queda fuera de ella es fuera de limites, y se pinta a cuadritos
	call color_fuera		;4b43   ; el color segun el hoyo
	ld hl,00030h		;4b46   ; desde la fila 48, columna 0
	ld (0e002h),hl		;4b49   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	call sitio_vram		;4b4c
	call 0004ah		;4b4f   ; BIOS RDVRM - Reads the content of VRAM
	and a			;4b52   ; si el campo empieza en la esquina, no se hace nada
	jp z,L_4C84		;4b53
	ld b,090h		;4b56   ; 144 filas
fuera_fila:		; Una fila entera: todo el rough, el de dentro y el de fuera
	push bc			;4b58
fuera_casilla:		; De ocho en ocho puntos
	call sitio_vram		;4b59
	call 0004ah		;4b5c   ; BIOS RDVRM - Reads the content of VRAM
	cp 0ffh		;4b5f   ; los ocho encendidos: rough
	jr nz,fuera_sigue		;4b61
	ld de,02000h		;4b63   ; su color
	and a			;4b66
	sbc hl,de		;4b67
	call 0004ah		;4b69   ; BIOS RDVRM - Reads the content of VRAM
	cp 0b3h		;4b6c   ; y nada dibujado encima
	jr nz,fuera_sigue		;4b6e
	ld a,(0e096h)		;4b70   ; 0xE096: el color de fuera del campo: 0xB1 en los hoyos 1 a 9, 0xB5 en los demas
	call 0004dh		;4b73   ; BIOS WRTVRM - Writes data in VRAM | el amarillo sigue igual, pero el fondo ya no es verde sino el de fuera
fuera_sigue:		; Ocho columnas mas
	ld hl,0e003h		;4b76   ; 0xE003: columna del punto
	ld a,(hl)			;4b79
	add a,008h		;4b7a
	ld (hl),a			;4b7c
	and a			;4b7d   ; hasta dar la vuelta
	jr nz,fuera_casilla		;4b7e
	dec hl			;4b80
	inc (hl)			;4b81   ; la fila siguiente
	pop bc			;4b82
	djnz fuera_fila		;4b83
	ld de,0e700h		;4b85   ; la lista de puntos del contorno, dos bytes cada uno
	xor a			;4b88   ; desde la columna 0
	ld (0e003h),a		;4b89   ; 0xE003: columna del punto
contorno_izquierda:		; La primera columna donde hay algo dibujado
	call busca_arriba		;4b8c
	and a			;4b8f
	jr z,contorno_esquina		;4b90   ; aqui
	ld hl,0e003h		;4b92   ; 0xE003: columna del punto
	ld a,(hl)			;4b95
	add a,008h		;4b96   ; ocho mas
	ld (hl),a			;4b98
	jr contorno_izquierda		;4b99
contorno_esquina:		; Dos puntos a la izquierda de lo primero que hay
	ld hl,(0e002h)		;4b9b   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	ld a,l			;4b9e
	add a,008h		;4b9f   ; ocho filas mas abajo
	ld (de),a			;4ba1
	inc de			;4ba2
	ld a,h			;4ba3
	sub 007h		;4ba4   ; siete columnas antes
	ld (de),a			;4ba6
	inc de			;4ba7
	ld a,l			;4ba8
	sub 00ch		;4ba9   ; y doce filas mas arriba
	ld (de),a			;4bab
	inc de			;4bac
	ld a,h			;4bad
	add a,008h		;4bae   ; ocho columnas despues
	ld (de),a			;4bb0
	inc de			;4bb1
	ld a,h			;4bb2
	add a,008h		;4bb3
	ld (0e003h),a		;4bb5   ; 0xE003: columna del punto
contorno_arriba:		; Por arriba, de izquierda a derecha, un punto por columna
	call busca_arriba		;4bb8
	and a			;4bbb
	jr nz,contorno_arriba_sigue		;4bbc   ; columna vacia
	ld hl,(0e002h)		;4bbe   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	ld a,l			;4bc1
	sub 00ch		;4bc2   ; doce filas por encima
	ld (de),a			;4bc4
	inc de			;4bc5
	ld (0e04dh),a		;4bc6   ; se apunta el ultimo
	ld a,h			;4bc9
	add a,008h		;4bca
	ld (de),a			;4bcc
	inc de			;4bcd
	ld (0e04eh),a		;4bce   ; 0xE04E: la ultima columna apuntada del contorno del campo
contorno_arriba_sigue:		; Ocho columnas mas
	ld hl,0e003h		;4bd1   ; 0xE003: columna del punto
	ld a,(hl)			;4bd4
	add a,008h		;4bd5
	ld (hl),a			;4bd7
	jr nz,contorno_arriba		;4bd8   ; hasta la derecha
	ld hl,(0e04dh)		;4bda   ; la esquina de la derecha
	ld a,l			;4bdd
	add a,004h		;4bde   ; cuatro filas mas abajo
	ld (de),a			;4be0
	inc de			;4be1
	ld a,h			;4be2
	add a,00eh		;4be3   ; y catorce columnas mas
	ld (de),a			;4be5
	inc de			;4be6
	ld a,0f0h		;4be7   ; y ahora de derecha a izquierda, por abajo
	ld (0e003h),a		;4be9   ; 0xE003: columna del punto
contorno_derecha:		; La primera columna con algo, desde la columna 240
	call busca_abajo		;4bec
	and a			;4bef
	jr z,contorno_esquina_2		;4bf0   ; aqui
	ld hl,0e003h		;4bf2   ; 0xE003: columna del punto
	ld a,(hl)			;4bf5
	sub 008h		;4bf6   ; ocho menos
	ld (hl),a			;4bf8
	jr nc,contorno_derecha		;4bf9   ; si no hay nada
	jp L_4C84		;4bfb   ; no se dibuja
contorno_esquina_2:		; Dos puntos a la derecha
	ld hl,(0e002h)		;4bfe   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	ld a,l			;4c01
	ld (de),a			;4c02
	inc de			;4c03
	ld a,h			;4c04
	add a,015h		;4c05   ; 21 columnas mas
	ld (de),a			;4c07
	inc de			;4c08
	ld a,l			;4c09
	add a,00ch		;4c0a   ; doce filas por debajo
	ld (de),a			;4c0c
	inc de			;4c0d
	ld a,h			;4c0e
	add a,008h		;4c0f   ; ocho columnas mas
	ld (de),a			;4c11
	inc de			;4c12
	ld a,h			;4c13
	sub 008h		;4c14   ; ocho menos
	ld (0e003h),a		;4c16   ; 0xE003: columna del punto
contorno_abajo:		; Por abajo, de derecha a izquierda
	call busca_abajo		;4c19
	and a			;4c1c
	jr nz,contorno_abajo_sigue		;4c1d   ; columna vacia
	ld hl,(0e002h)		;4c1f   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	ld a,l			;4c22
	add a,00ch		;4c23   ; doce filas por debajo
	ld (de),a			;4c25
	inc de			;4c26
	ld (0e04dh),a		;4c27   ; 0xE04D: la ultima fila apuntada del contorno del campo
	ld a,h			;4c2a
	add a,008h		;4c2b   ; ocho columnas mas
	ld (de),a			;4c2d
	inc de			;4c2e
	ld (0e04eh),a		;4c2f   ; 0xE04E: la ultima columna apuntada del contorno del campo
contorno_abajo_sigue:		; Ocho columnas menos
	ld hl,0e003h		;4c32   ; 0xE003: columna del punto
	ld a,(hl)			;4c35
	sub 008h		;4c36
	ld (hl),a			;4c38
	jr nz,contorno_abajo		;4c39   ; hasta la izquierda
	ld hl,(0e04dh)		;4c3b   ; el ultimo punto
	ld a,l			;4c3e
	sub 007h		;4c3f   ; siete filas mas arriba
	ld (de),a			;4c41
	inc de			;4c42
	ld a,h			;4c43
	sub 007h		;4c44   ; siete columnas menos
	ld (de),a			;4c46
	inc de			;4c47
	ex de,hl			;4c48
	ld de,(0e700h)		;4c49   ; y se cierra: el primero otra vez
	ld (hl),e			;4c4d
	inc hl			;4c4e
	ld (hl),d			;4c4f
	inc hl			;4c50
	ex de,hl			;4c51
	ld hl,(0e700h)		;4c52   ; 0xE700: los pasos del golpe en filas
	ex de,hl			;4c55   ; y el segundo de la lista
	ld (hl),e			;4c56
	inc hl			;4c57
	ld (hl),d			;4c58
	inc hl			;4c59
	ex de,hl			;4c5a
	xor a			;4c5b   ; el 0 es el final
	ld (de),a			;4c5c
	ld hl,0e700h		;4c5d   ; 0xE700: los pasos del golpe en filas
	ld c,000h		;4c60   ; cuantos bytes
contorno_cuenta:		; Hasta el 0
	ld a,(hl)			;4c62
	inc hl			;4c63
	inc c			;4c64
	and a			;4c65
	jr nz,contorno_cuenta		;4c66
	and a			;4c68
	sra c		;4c69   ; dos por punto
	ld a,c			;4c6b
	ld (0e01fh),a		;4c6c   ; 0xE01F: contador: los puntos del contorno, o los pasos hasta el siguiente frenazo en el green
	sla c		;4c6f
	ld b,000h		;4c71
	ld hl,0e700h		;4c73   ; 0xE700: los pasos del golpe en filas
	ld de,0e100h		;4c76   ; donde los quiere la curva
	ldir		;4c79
	call curva		;4c7b   ; la curva de fuera
	call borde		;4c7e   ; las matas del borde
	call cuadritos		;4c81   ; y los cuadritos
L_4C84:
	ret			;4c84
busca_arriba:		; La primera fila con algo dibujado en dos caracteres seguidos, desde la fila 48; A = 0 si la hay
	ld a,030h		;4c85
	ld (0e002h),a		;4c87   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
busca_arriba_fila:		; Una fila
	call sitio_vram_de		;4c8a
	call 0004ah		;4c8d   ; BIOS RDVRM - Reads the content of VRAM
	cp 0ffh		;4c90   ; nada en este
	jr z,busca_arriba_otro		;4c92
busca_arriba_si:		; Hay algo
	xor a			;4c94
	ret z			;4c95
busca_arriba_otro:		; El caracter de al lado
	ld hl,0e003h		;4c96   ; 0xE003: columna del punto
	ld a,(hl)			;4c99
	add a,008h		;4c9a
	ld (hl),a			;4c9c
	call sitio_vram_de		;4c9d
	ld a,(0e003h)		;4ca0   ; 0xE003: columna del punto
	sub 008h		;4ca3
	ld (0e003h),a		;4ca5   ; 0xE003: columna del punto
	call 0004ah		;4ca8   ; BIOS RDVRM - Reads the content of VRAM
	cp 0ffh		;4cab   ; nada tampoco
	jr nz,busca_arriba_si		;4cad
	ld hl,0e002h		;4caf   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	inc (hl)			;4cb2
	ld a,(hl)			;4cb3
	cp 0c0h		;4cb4   ; hasta la fila 192
	ret z			;4cb6
	jr busca_arriba_fila		;4cb7
busca_abajo:		; Lo mismo desde la fila 191 hacia arriba
	ld a,0bfh		;4cb9
	ld (0e002h),a		;4cbb   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
busca_abajo_fila:		; Una fila
	call sitio_vram_de		;4cbe
	call 0004ah		;4cc1   ; BIOS RDVRM - Reads the content of VRAM
	cp 0ffh		;4cc4   ; nada en este
	jr z,busca_abajo_otro		;4cc6
busca_abajo_si:		; Hay algo
	xor a			;4cc8
	ret			;4cc9
busca_abajo_otro:		; El caracter de al lado
	ld hl,0e003h		;4cca   ; 0xE003: columna del punto
	ld a,(hl)			;4ccd
	add a,008h		;4cce
	ld (hl),a			;4cd0
	call sitio_vram_de		;4cd1
	ld a,(0e003h)		;4cd4   ; 0xE003: columna del punto
	sub 008h		;4cd7
	ld (0e003h),a		;4cd9   ; 0xE003: columna del punto
	call 0004ah		;4cdc   ; BIOS RDVRM - Reads the content of VRAM
	cp 0ffh		;4cdf   ; nada tampoco
	jr nz,busca_abajo_si		;4ce1
	ld hl,0e002h		;4ce3   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	dec (hl)			;4ce6
	ld a,(hl)			;4ce7
	cp 02fh		;4ce8   ; hasta la fila 47
	ret z			;4cea
	jr busca_abajo_fila		;4ceb
cuadritos:		; Lo de fuera, a cuadritos: un punto si y otro no
	ld hl,00600h		;4ced   ; los colores del campo
	ld bc,01200h		;4cf0   ; 4.608 bytes
cuadritos_byte:		; Los bytes con el color de fuera
	call 0004ah		;4cf3   ; BIOS RDVRM - Reads the content of VRAM
	and 00fh		;4cf6   ; el fondo: verde claro es el campo
	push af			;4cf8
	ld a,(0e096h)		;4cf9   ; 0xE096: el color de fuera del campo: 0xB1 en los hoyos 1 a 9, 0xB5 en los demas
	and 00fh		;4cfc   ; el fondo de fuera: negro o azul claro
	pop de			;4cfe
	cp d			;4cff
	jr nz,cuadritos_sigue		;4d00   ; es del campo
	ld de,02000h		;4d02   ; los patrones, 0x2000 por encima
	push hl			;4d05
	add hl,de			;4d06
	call 0004ah		;4d07   ; BIOS RDVRM - Reads the content of VRAM
	bit 0,l		;4d0a   ; las filas impares, al contrario
	jr nz,cuadritos_impar		;4d0c
	or 0aah		;4d0e   ; 1, 0, 1, 0...
	jr cuadritos_pone		;4d10
cuadritos_impar:		; 0, 1, 0, 1...
	or 055h		;4d12
cuadritos_pone:		; Encima de lo que haya
	call 0004dh		;4d14   ; BIOS WRTVRM - Writes data in VRAM
	pop hl			;4d17
cuadritos_sigue:		; El siguiente
	inc hl			;4d18
	dec bc			;4d19
	ld a,b			;4d1a   ; queda alguno
	or c			;4d1b
	jr nz,cuadritos_byte		;4d1c
	ret			;4d1e
suelta:		; Espera a que se suelte el boton; con una direccion apretada, espera lo de la repeticion: 80 vueltas la primera vez y 32 las demas
	call lee_mandos		;4d1f
	ld a,(0e008h)		;4d22   ; 0xE008: botones: bit 0 el 1 (espacio, Z, A), bit 1 el 2 (X, B)
	jr nz,suelta		;4d25   ; sigue apretado
	ld a,(0e007h)		;4d27   ; 0xE007: direccion pedida: 0 derecha, 2 arriba, 4 izquierda, 6 abajo, impares en diagonal, 8 ninguna
	cp 008h		;4d2a   ; ninguna direccion
	jr z,suelta_libre		;4d2c
	ld b,001h		;4d2e
	call espera		;4d30
	ld hl,0e09ah		;4d33   ; 0xE09A: lo que espera un mando mantenido antes de repetir
	dec (hl)			;4d36
	jr nz,suelta		;4d37   ; aun no toca
	ld a,020h		;4d39   ; la proxima, antes
	ld (0e09ah),a		;4d3b   ; 0xE09A: lo que espera un mando mantenido antes de repetir
	ret			;4d3e
suelta_libre:		; Suelto: la proxima vez espera mas
	ld a,050h		;4d3f
	ld (0e09ah),a		;4d41   ; 0xE09A: lo que espera un mando mantenido antes de repetir
	ld b,001h		;4d44
	call espera		;4d46
	ret			;4d49
borde:		; Vacia lo de fuera: columna a columna, byte a byte, hasta dar con la curva por arriba y por abajo; lo que queda hasta ella, con el relleno
	xor a			;4d4a   ; ninguna semilla
	ld (0e07bh),a		;4d4b   ; 0xE07B: contador de uso general: matas del borde, pasos hasta salir del agua, sumas de la tarjeta, bola en el agujero
	ld hl,00030h		;4d4e   ; desde la fila 48
	ld (0e002h),hl		;4d51   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	ld de,0ea00h		;4d54   ; la lista de semillas
borde_arriba:		; Columna a columna
	call sitio_vram_de		;4d57
	call 0004ah		;4d5a   ; BIOS RDVRM - Reads the content of VRAM
	cp 0ffh		;4d5d   ; no esta lleno
	jr nz,borde_arriba_sigue		;4d5f
	ld hl,0e002h		;4d61   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	dec (hl)			;4d64
borde_arriba_baja:		; Vacia esta columna hasta dar con la curva
	ld hl,0e002h		;4d65   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	inc (hl)			;4d68
	ld a,(hl)			;4d69
	cp 0c0h		;4d6a   ; hasta la fila 192
	jr z,borde_arriba_sigue		;4d6c
	call sitio_vram_de		;4d6e
	call 0004ah		;4d71   ; BIOS RDVRM - Reads the content of VRAM
	cp 0ffh		;4d74   ; aqui esta
	jr nz,borde_arriba_tapa		;4d76
	xor a			;4d78   ; fila vacia
	call 0004dh		;4d79   ; BIOS WRTVRM - Writes data in VRAM
	jr borde_arriba_baja		;4d7c
borde_arriba_tapa:		; La ultima fila que vacio se vuelve a llenar, para rellenar desde ella
	ld hl,0e002h		;4d7e   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	dec (hl)			;4d81
	call sitio_vram_de		;4d82
	ld a,0ffh		;4d85
	call 0004dh		;4d87   ; BIOS WRTVRM - Writes data in VRAM | es la semilla: su fila y columna
	ld hl,(0e002h)		;4d8a   ; a la lista
	ex de,hl			;4d8d
	ld (hl),e			;4d8e
	inc hl			;4d8f
	ld (hl),d			;4d90
	inc hl			;4d91
	ex de,hl			;4d92
	ld hl,0e07bh		;4d93   ; 0xE07B: contador de uso general: matas del borde, pasos hasta salir del agua, sumas de la tarjeta, bola en el agujero
	inc (hl)			;4d96
borde_arriba_sigue:		; Ocho columnas mas
	ld a,030h		;4d97
	ld (0e002h),a		;4d99   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	ld hl,0e003h		;4d9c   ; 0xE003: columna del punto
	ld a,(hl)			;4d9f
	add a,008h		;4da0
	ld (hl),a			;4da2
	jr nz,borde_arriba		;4da3   ; hasta la derecha
borde_abajo:		; Lo mismo desde la fila 191 hacia arriba
	ld a,0bfh		;4da5
	ld (0e002h),a		;4da7   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	call sitio_vram_de		;4daa
	call 0004ah		;4dad   ; BIOS RDVRM - Reads the content of VRAM
	cp 0ffh		;4db0   ; no esta lleno
	jr nz,borde_abajo_sigue		;4db2
	ld hl,0e002h		;4db4   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	inc (hl)			;4db7
borde_abajo_sube:		; Vacia esta columna hasta la curva
	ld hl,0e002h		;4db8   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	dec (hl)			;4dbb
	ld a,(hl)			;4dbc
	cp 030h		;4dbd   ; hasta la fila 48
	jr z,borde_abajo_sigue		;4dbf
	call sitio_vram_de		;4dc1
	call 0004ah		;4dc4   ; BIOS RDVRM - Reads the content of VRAM
	cp 0ffh		;4dc7   ; aqui esta
	jr nz,borde_abajo_tapa		;4dc9
	xor a			;4dcb   ; fila vacia
	call 0004dh		;4dcc   ; BIOS WRTVRM - Writes data in VRAM
	jr borde_abajo_sube		;4dcf
borde_abajo_tapa:		; La ultima fila que vacio se vuelve a llenar
	ld hl,0e002h		;4dd1   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	inc (hl)			;4dd4
	call sitio_vram_de		;4dd5
	ld a,0ffh		;4dd8
	call 0004dh		;4dda   ; BIOS WRTVRM - Writes data in VRAM | la semilla
	ld hl,(0e002h)		;4ddd   ; a la lista
	ex de,hl			;4de0
	ld (hl),e			;4de1
	inc hl			;4de2
	ld (hl),d			;4de3
	inc hl			;4de4
	ex de,hl			;4de5
	ld hl,0e07bh		;4de6   ; 0xE07B: contador de uso general: matas del borde, pasos hasta salir del agua, sumas de la tarjeta, bola en el agujero
	inc (hl)			;4de9
borde_abajo_sigue:		; Ocho columnas mas
	ld hl,0e003h		;4dea   ; 0xE003: columna del punto
	ld a,(hl)			;4ded
	add a,008h		;4dee
	ld (hl),a			;4df0
	jr nz,borde_abajo		;4df1   ; hasta la derecha
	ld a,(0e07bh)		;4df3   ; cuantas semillas
	and a			;4df6   ; ninguna
	jr z,L_4E0E		;4df7
	ld hl,0ea00h		;4df9   ; 0xEA00: mapa de cuestas del green, 32 por fila
	ld b,a			;4dfc
borde_rellena:		; Rellena desde cada una
	push bc			;4dfd
	ld e,(hl)			;4dfe   ; su fila y columna
	inc hl			;4dff
	ld d,(hl)			;4e00
	inc hl			;4e01
	ld (0e002h),de		;4e02   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	push hl			;4e06
	call rellena		;4e07   ; el relleno para en lo que ya este vacio
	pop hl			;4e0a
	pop bc			;4e0b
	djnz borde_rellena		;4e0c
L_4E0E:
	ret			;4e0e
color_fuera:		; El color de fuera: 0xB1 (negro) en los hoyos 1 a 9 y 0xB5 (azul claro) en los demas
	ld a,(0e081h)		;4e0f   ; 0xE081: numero del hoyo, 1 a 18
	cp 00ah		;4e12   ; del 10 en adelante
	jr c,color_fuera_ida		;4e14
	ld a,0b5h		;4e16   ; amarillo claro y azul claro
	jr color_fuera_pone		;4e18
color_fuera_ida:		; Amarillo claro y negro
	ld a,0b1h		;4e1a
color_fuera_pone:		; Se guarda
	ld (0e096h),a		;4e1c   ; 0xE096: el color de fuera del campo: 0xB1 en los hoyos 1 a 9, 0xB5 en los demas
	ret			;4e1f
sitio_vram_de:		; 0x4641 sin perder DE
	push de			;4e20
	call sitio_vram		;4e21
	pop de			;4e24
	ret			;4e25

; ----------------------------------------------------------------------
; DATOS letras_numeros: Las cifras 0-9, 8x8
;   0x4e26..0x4e76  (80 bytes)
DATA_letras_numeros:
	defb 01ch,026h,063h,063h,063h,032h,01ch,000h	; 4e26  .&ccc2..
	defb 00ch,01ch,00ch,00ch,00ch,00ch,03fh,000h	; 4e2e  ......?.
	defb 03eh,063h,007h,01eh,03ch,070h,07fh,000h	; 4e36  >c..<p..
	defb 03fh,006h,00ch,01eh,003h,063h,03eh,000h	; 4e3e  ?....c>.
	defb 00eh,01eh,036h,066h,07fh,006h,006h,000h	; 4e46  ..6f....
	defb 07eh,060h,07eh,003h,003h,063h,03eh,000h	; 4e4e  ~`~..c>.
	defb 01eh,030h,060h,07eh,063h,063h,03eh,000h	; 4e56  .0`~cc>.
	defb 07fh,063h,006h,00ch,018h,018h,018h,000h	; 4e5e  .c......
	defb 03ch,062h,072h,03ch,04fh,043h,03eh,000h	; 4e66  <br<OC>.
	defb 03eh,063h,063h,03fh,003h,006h,03ch,000h	; 4e6e  >cc?..<.

; ----------------------------------------------------------------------
; DATOS letra_pacman: El Pac-Man que marca la opcion del menu
;   0x4e76..0x4e7e  (8 bytes)
DATA_letra_pacman:
	defb 038h,07ch,0f8h,0f0h,0f8h,07ch,038h,000h	; 4e76  8|...|8.

; ----------------------------------------------------------------------
; DATOS letras: El punto y las letras A-Z; en el hueco de la J hay otro punto
;   y en el de la Q una "m"
;   0x4e7e..0x4f56  (216 bytes)
DATA_letras:
	defb 000h,000h,000h,000h,000h,018h,018h,000h	; 4e7e  ........
	defb 01ch,036h,063h,063h,07fh,063h,063h,000h	; 4e86  .6cc.cc.
	defb 07eh,063h,063h,07eh,063h,063h,07eh,000h	; 4e8e  ~cc~cc~.
	defb 01eh,033h,060h,060h,060h,033h,01eh,000h	; 4e96  .3```3..
	defb 07ch,066h,063h,063h,063h,066h,07ch,000h	; 4e9e  |fcccf|.
	defb 03fh,030h,030h,03eh,030h,030h,03fh,000h	; 4ea6  ?00>00?.
	defb 07fh,060h,060h,07eh,060h,060h,060h,000h	; 4eae  .``~```.
	defb 01fh,030h,060h,067h,063h,033h,01fh,000h	; 4eb6  .0`gc3..
	defb 063h,063h,063h,07fh,063h,063h,063h,000h	; 4ebe  ccc.ccc.
	defb 03fh,00ch,00ch,00ch,00ch,00ch,03fh,000h	; 4ec6  ?.....?.
	defb 000h,000h,000h,000h,000h,030h,030h,000h	; 4ece  .....00.
	defb 063h,066h,06ch,078h,07ch,06eh,067h,000h	; 4ed6  cflx|ng.
	defb 030h,030h,030h,030h,030h,030h,03fh,000h	; 4ede  000000?.
	defb 063h,077h,07fh,07fh,06bh,063h,063h,000h	; 4ee6  cw..kcc.
	defb 063h,073h,07bh,07fh,06fh,067h,063h,000h	; 4eee  cs{.ogc.
	defb 03eh,063h,063h,063h,063h,063h,03eh,000h	; 4ef6  >ccccc>.
	defb 07eh,063h,063h,063h,07eh,060h,060h,000h	; 4efe  ~ccc~``.
	defb 000h,000h,000h,076h,049h,049h,049h,000h	; 4f06  ...vIII.
	defb 07eh,063h,063h,067h,07ch,06eh,067h,000h	; 4f0e  ~ccg|ng.
	defb 03ch,066h,060h,03eh,003h,063h,03eh,000h	; 4f16  <f`>.c>.
	defb 03fh,00ch,00ch,00ch,00ch,00ch,00ch,000h	; 4f1e  ?.......
	defb 063h,063h,063h,063h,063h,063h,03eh,000h	; 4f26  cccccc>.
	defb 063h,063h,063h,077h,03eh,01ch,008h,000h	; 4f2e  cccw>...
	defb 063h,063h,06bh,07fh,07fh,077h,063h,000h	; 4f36  cck..wc.
	defb 063h,077h,07fh,07fh,06bh,063h,063h,000h	; 4f3e  cw..kcc.
	defb 033h,033h,033h,01eh,00ch,00ch,00ch,000h	; 4f46  333.....
	defb 07fh,007h,00eh,01ch,038h,070h,07fh,000h	; 4f4e  ....8p..

; ----------------------------------------------------------------------
; DATOS letras_namcot: Un espacio, el (C) y los ocho trozos del logotipo de
;   namcot
;   0x4f56..0x4fa6  (80 bytes)
DATA_letras_namcot:
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 4f56  ........
	defb 03ch,042h,099h,0a1h,0a1h,099h,042h,03ch	; 4f5e  <B....B<
	defb 03fh,03fh,030h,030h,030h,030h,030h,030h	; 4f66  ??000000
	defb 087h,0c7h,0c0h,0c7h,0cfh,0ceh,0cfh,0c7h	; 4f6e  ........
	defb 0f1h,0f9h,039h,0f9h,0f9h,039h,0f9h,0f9h	; 4f76  ..9..9..
	defb 0ffh,0ffh,099h,099h,099h,099h,099h,099h	; 4f7e  ........
	defb 00fh,09fh,098h,098h,098h,098h,09fh,08fh	; 4f86  ........
	defb 0e3h,0e7h,006h,006h,006h,006h,0e7h,0e3h	; 4f8e  ........
	defb 0f8h,0fch,00ch,00ch,00ch,00ch,0fch,0f8h	; 4f96  ........
	defb 0feh,0feh,038h,038h,038h,038h,038h,038h	; 4f9e  ..888888

; ----------------------------------------------------------------------
; DATOS dibujo_green: El green en el mapa del hoyo, 32x16 en dos mitades
;   0x4fa6..0x4fe6  (64 bytes)
DATA_dibujo_green:
	defb 000h,003h,00fh,01fh,03fh,03fh,07fh,07fh,07fh,07fh,03fh,03fh,01fh,007h,000h,000h	; 4fa6  ....??....??....
	defb 07eh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,000h	; 4fb6  ~...............
	defb 000h,0c0h,0f0h,0f8h,0fch,0fch,0feh,0feh,0feh,0feh,0fch,0fch,0f8h,0e0h,000h,000h	; 4fc6  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 4fd6  ................

; ----------------------------------------------------------------------
; DATOS dibujo_salida: La salida, 16x16
;   0x4fe6..0x5006  (32 bytes)
DATA_dibujo_salida:
	defb 000h,000h,03fh,03fh,03fh,03fh,07fh,07fh,07fh,07fh,0ffh,0ffh,0ffh,07fh,000h,000h	; 4fe6  ..????..........
	defb 000h,000h,0feh,0ffh,0ffh,0ffh,0feh,0feh,0feh,0feh,0fch,0fch,0fch,0fch,000h,000h	; 4ff6  ................

; ----------------------------------------------------------------------
; DATOS dibujos_bunker: Los cuatro bunkers: el 1 y el 3 de 32x16, el 2 y el 4
;   de 16x32
;   0x5006..0x5106  (256 bytes)
DATA_dibujos_bunker:
	defb 01fh,03fh,07fh,07fh,0ffh,0ffh,0ffh,0ffh,07fh,07fh,03fh,01fh,00fh,007h,003h,000h	; 5006  .?........?.....
	defb 0c0h,0f0h,0fch,0feh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,07fh	; 5016  ................
	defb 000h,001h,007h,00fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0f8h	; 5026  ................
	defb 0f0h,0fch,0feh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh,0fch,0f8h,0f0h,0f0h,0e0h,0c0h,000h	; 5036  ................
	defb 00fh,03fh,07fh,07fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,07fh,07fh,03fh,03fh,03fh,03fh	; 5046  .?..........????
	defb 000h,0c0h,0e0h,0f0h,0f8h,0fch,0fch,0feh,0feh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh,0f8h	; 5056  ................
	defb 07fh,07fh,07fh,07fh,07fh,07fh,07fh,07fh,03fh,01fh,01fh,00fh,00fh,007h,003h,000h	; 5066  ........?.......
	defb 0f0h,0e0h,0e0h,0f0h,0fch,0feh,0feh,0ffh,0ffh,0ffh,0feh,0feh,0fch,0fch,0f0h,000h	; 5076  ................
	defb 001h,007h,00fh,00fh,01fh,03fh,03fh,07fh,0ffh,0ffh,0ffh,07fh,03fh,00fh,003h,000h	; 5086  .....??.....?...
	defb 0e0h,0fch,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh,0f8h,0f0h,000h	; 5096  ................
	defb 007h,01fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,03fh,01fh,007h,000h	; 50a6  ............?...
	defb 080h,0e0h,0f0h,0f0h,0f8h,0fch,0feh,0ffh,0ffh,0feh,0feh,0fch,0fch,0f0h,0e0h,000h	; 50b6  ................
	defb 000h,003h,007h,00fh,00fh,01fh,01fh,03fh,03fh,07fh,0ffh,0ffh,0ffh,0ffh,07fh,07fh	; 50c6  .......??.......
	defb 000h,0c0h,0f0h,0f8h,0fch,0fch,0feh,0feh,0ffh,0ffh,0ffh,0feh,0feh,0fch,0fch,0fch	; 50d6  ................
	defb 0ffh,0ffh,07fh,07fh,03fh,03fh,03fh,07fh,07fh,0ffh,0ffh,0ffh,0ffh,07fh,00fh,000h	; 50e6  ....???.........
	defb 0f8h,0f0h,0f0h,0e0h,0e0h,0f0h,0f0h,0f8h,0fch,0fch,0feh,0fch,0f8h,0f0h,0c0h,000h	; 50f6  ................

; ----------------------------------------------------------------------
; DATOS dibujos_agua: Los cuatro lagos, 32x32; el tercero es un Pac-Man, y
;   solo sale en el hoyo 11
;   0x5106..0x5306  (512 bytes)
DATA_dibujos_agua:
	defb 000h,000h,000h,001h,007h,00fh,01fh,01fh,03fh,03fh,03fh,03fh,01fh,01fh,00fh,007h	; 5106  ........????....
	defb 000h,000h,03fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 5116  ..?.............
	defb 007h,007h,00fh,00fh,01fh,01fh,03fh,03fh,03fh,03fh,03fh,01fh,00fh,001h,000h,000h	; 5126  ......?????.....
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,01fh,000h	; 5136  ................
	defb 000h,000h,0f8h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 5146  ................
	defb 000h,000h,000h,000h,0c0h,0e0h,0f0h,0f8h,0f8h,0fch,0fch,0fch,0fch,0fch,0f8h,0f8h	; 5156  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0f0h,000h	; 5166  ................
	defb 0f8h,0f0h,0f0h,0f0h,0f0h,0f8h,0f8h,0f8h,0f8h,0f0h,0f0h,0e0h,0c0h,000h,000h,000h	; 5176  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 5186  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,001h,001h,001h,003h,003h,007h,007h,00fh	; 5196  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 51a6  ................
	defb 00fh,01fh,01fh,01fh,03fh,03fh,03fh,03fh,03fh,03fh,07fh,07fh,07fh,07fh,07fh,07fh	; 51b6  ....??????......
	defb 07fh,07fh,07fh,07fh,07fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 51c6  ................
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0e0h,0e0h,0e0h,0c0h,0c0h,0c0h,080h,080h,000h,000h,000h	; 51d6  ................
	defb 0feh,0fch,0fch,0fch,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; 51e6  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 51f6  ................
	defb 000h,000h,000h,000h,003h,007h,00fh,00fh,01fh,01fh,03fh,03fh,03fh,07fh,07fh,07fh	; 5206  ..........???...
	defb 000h,007h,03fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 5216  ..?.............
	defb 07fh,07fh,07fh,03fh,03fh,03fh,01fh,01fh,00fh,00fh,007h,003h,000h,000h,000h,000h	; 5226  ...???..........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,03fh,007h,000h	; 5236  .............?..
	defb 000h,0e0h,0fch,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh,0fch,0f8h,0f0h,0e0h,0c0h,080h	; 5246  ................
	defb 000h,000h,000h,000h,0c0h,0e0h,0c0h,080h,000h,000h,000h,000h,000h,000h,000h,000h	; 5256  ................
	defb 080h,0c0h,0e0h,0f0h,0f8h,0fch,0feh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0fch,0e0h,000h	; 5266  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,080h,0c0h,0e0h,0c0h,000h,000h,000h,000h	; 5276  ................
	defb 000h,007h,00fh,01fh,01fh,03fh,03fh,03fh,03fh,03fh,07fh,07fh,07fh,07fh,07fh,03fh	; 5286  .....?????.....?
	defb 000h,000h,080h,0c0h,0e0h,0e1h,0f3h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 5296  ................
	defb 03fh,01fh,00fh,007h,001h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 52a6  ?...............
	defb 0ffh,0ffh,0cfh,083h,080h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 52b6  ................
	defb 000h,000h,000h,000h,0e0h,0f0h,0f8h,0fch,0fch,0fch,0fch,0feh,0feh,0feh,0feh,0feh	; 52c6  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 52d6  ................
	defb 0fch,0fch,0fch,0fch,0f8h,060h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 52e6  .....`..........
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 52f6  ................

; ----------------------------------------------------------------------
; DATOS letras_marco: Los trozos del marco de los golpes y de los rotulos,
;   caracteres 0x90-0x9C
;   0x5306..0x536e  (104 bytes)
DATA_letras_marco:
	defb 000h,000h,000h,001h,007h,00fh,00fh,01fh	; 5306  ........
	defb 000h,000h,000h,0ffh,0ffh,0ffh,0ffh,0ffh	; 530e  ........
	defb 07fh,0ffh,000h,0ffh,0ffh,0ffh,0ffh,0ffh	; 5316  ........
	defb 0feh,0ffh,000h,0ffh,0ffh,0ffh,0ffh,0ffh	; 531e  ........
	defb 000h,000h,000h,080h,0e0h,0f0h,0f0h,0f8h	; 5326  ........
	defb 01fh,01fh,01fh,01fh,01fh,01fh,01fh,01fh	; 532e  ........
	defb 0f8h,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h	; 5336  ........
	defb 01fh,00fh,00fh,007h,001h,000h,000h,000h	; 533e  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,000h,000h,000h	; 5346  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,000h,0ffh,0ffh	; 534e  ........
	defb 0f8h,0f0h,0f0h,0e0h,080h,000h,000h,000h	; 5356  ........
	defb 0ffh,0ffh,0ffh,0ffh,07fh,03fh,000h,000h	; 535e  .....?..
	defb 0ffh,0ffh,0ffh,0ffh,0feh,0fch,000h,000h	; 5366  ........

; ----------------------------------------------------------------------
; DATOS letras_panel: Los trozos de la derecha del panel, caracteres 0xA0-0xAF
;   0x536e..0x53ee  (128 bytes)
DATA_letras_panel:
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 536e  ........
	defb 002h,003h,002h,002h,002h,000h,000h,024h	; 5376  .......$
	defb 040h,040h,0c0h,040h,040h,000h,000h,000h	; 537e  @@.@@...
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 5386  ........
	defb 000h,000h,000h,001h,000h,000h,088h,0a8h	; 538e  ........
	defb 028h,03ah,06ch,0deh,07ch,038h,018h,01dh	; 5396  (:l.|8..
	defb 030h,07ch,07eh,07fh,0ffh,0fch,0feh,0ffh	; 539e  0|~.....
	defb 000h,000h,000h,000h,080h,0c0h,00fh,008h	; 53a6  ........
	defb 0a8h,070h,050h,000h,000h,000h,000h,000h	; 53ae  .pP.....
	defb 03fh,03fh,01fh,01fh,00fh,007h,001h,001h	; 53b6  ??......
	defb 0fch,0feh,0f8h,0f8h,0f0h,0e0h,080h,080h	; 53be  ........
	defb 00eh,008h,00fh,000h,000h,000h,000h,000h	; 53c6  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 53ce  ........
	defb 001h,000h,000h,001h,002h,001h,000h,003h	; 53d6  ........
	defb 080h,000h,000h,0c0h,000h,080h,040h,080h	; 53de  ......@.
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 53e6  ........

; ----------------------------------------------------------------------
; DATOS panel: Los nombres de las seis filas del panel de arriba, 32 por fila
;   0x53ee..0x54ae  (192 bytes)
DATA_panel:
	defb 024h,090h,091h,091h,092h,093h,091h,091h,094h,024h,024h,024h,024h,024h,024h,024h,024h,024h,001h,019h,024h,024h,024h,024h,024h,024h,024h,0a0h,0a1h,0a2h,0a3h,024h	; 53ee  $........$$$$$$$$$..$$$$$$$....$
	defb 024h,095h,084h,077h,078h,073h,084h,084h,096h,024h,04ch,03ch,048h,04bh,03eh,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,0a4h,0a5h,0a6h,0a7h,024h	; 540e  $..wxs...$L<HK>$$$$$$$$$$$$....$
	defb 024h,095h,084h,084h,084h,084h,07ah,084h,096h,024h,04ch,041h,048h,04dh,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,0a8h,0a9h,0aah,0abh,024h	; 542e  $.....z..$LAHM$$$$$$$$$$$$$....$
	defb 024h,095h,084h,079h,06ah,07bh,084h,084h,096h,024h,03ch,045h,04eh,03bh,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,0ach,0adh,0aeh,0afh,024h	; 544e  $..yj{...$<EN;$$$$$$$$$$$$$....$
	defb 024h,097h,098h,098h,099h,099h,098h,098h,09ah,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h	; 546e  $........$$$$$$$$$$$$$$$$$$$$$$$
	defb 024h,024h,024h,024h,09bh,09ch,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,016h,024h	; 548e  $$$$..$$$$$$$$$$$$$$$$$$$$$$$$.$

; ----------------------------------------------------------------------
; DATOS letras_signos: El "+", la "?" y el "-", caracteres 0x2B-0x2D
;   0x54ae..0x54c6  (24 bytes)
DATA_letras_signos:
	defb 000h,010h,010h,07ch,010h,010h,000h,000h	; 54ae  ...|....
	defb 03ch,046h,006h,00ch,018h,000h,018h,000h	; 54b6  <F......
	defb 000h,000h,000h,07ch,000h,000h,000h,000h	; 54be  ...|....

; ----------------------------------------------------------------------
; DATOS sprites_bola: La bola, siete tamanos segun la altura, 16x16; sus 16
;   primeros bytes se cargan tambien como los caracteres 0x2E y 0x2F: el punto
;   de "OB." es la bola
;   0x54c6..0x55a6  (224 bytes)
DATA_sprites_bola:
	defb 000h,000h,000h,000h,000h,000h,001h,003h,003h,001h,000h,000h,000h,000h,000h,000h	; 54c6  ................
	defb 000h,000h,000h,000h,000h,000h,080h,0c0h,0c0h,080h,000h,000h,000h,000h,000h,000h	; 54d6  ................
	defb 000h,000h,000h,000h,000h,001h,003h,003h,003h,003h,001h,000h,000h,000h,000h,000h	; 54e6  ................
	defb 000h,000h,000h,000h,000h,0c0h,0e0h,0e0h,0e0h,0e0h,0c0h,000h,000h,000h,000h,000h	; 54f6  ................
	defb 000h,000h,000h,000h,003h,007h,00fh,00fh,00fh,00fh,007h,003h,000h,000h,000h,000h	; 5506  ................
	defb 000h,000h,000h,000h,0c0h,0e0h,0f0h,0f0h,0f0h,0f0h,0e0h,0c0h,000h,000h,000h,000h	; 5516  ................
	defb 000h,000h,000h,003h,00fh,00fh,01fh,01fh,01fh,01fh,00fh,00fh,003h,000h,000h,000h	; 5526  ................
	defb 000h,000h,000h,0c0h,0f0h,0f0h,0f8h,0f8h,0f8h,0f8h,0f0h,0f0h,0c0h,000h,000h,000h	; 5536  ................
	defb 000h,000h,003h,00fh,01fh,01fh,03fh,03fh,03fh,03fh,01fh,01fh,00fh,003h,000h,000h	; 5546  ......????......
	defb 000h,000h,0c0h,0f0h,0f8h,0f8h,0fch,0fch,0fch,0fch,0f8h,0f8h,0f0h,0c0h,000h,000h	; 5556  ................
	defb 000h,003h,00fh,01fh,03fh,03fh,07fh,07fh,07fh,07fh,03fh,03fh,01fh,00fh,003h,000h	; 5566  ....??....??....
	defb 000h,0c0h,0f0h,0f8h,0fch,0fch,0feh,0feh,0feh,0feh,0fch,0fch,0f8h,0f0h,0c0h,000h	; 5576  ................
	defb 007h,01fh,03fh,07fh,07fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,07fh,07fh,03fh,01fh,007h	; 5586  ..?..........?..
	defb 0e0h,0f8h,0fch,0feh,0feh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh,0feh,0fch,0f8h,0e0h	; 5596  ................

; ----------------------------------------------------------------------
; DATOS sprites_sombra: Cuatro sprites de 16x16, los dibujos 0x28 a 0x34: la
;   sombra segun la altura; por encima de 24 no hay
;   0x55a6..0x5626  (128 bytes)
DATA_sprites_sombra:
	defb 000h,000h,000h,000h,000h,000h,001h,003h,003h,001h,000h,000h,000h,000h,000h,000h	; 55a6  ................
	defb 000h,000h,000h,000h,000h,000h,080h,0c0h,0c0h,080h,000h,000h,000h,000h,000h,000h	; 55b6  ................
	defb 000h,000h,000h,000h,000h,000h,000h,001h,003h,001h,000h,000h,000h,000h,000h,000h	; 55c6  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,080h,000h,000h,000h,000h,000h,000h,000h	; 55d6  ................
	defb 000h,000h,000h,000h,000h,000h,000h,001h,001h,000h,000h,000h,000h,000h,000h,000h	; 55e6  ................
	defb 000h,000h,000h,000h,000h,000h,000h,080h,080h,000h,000h,000h,000h,000h,000h,000h	; 55f6  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,001h,000h,000h,000h,000h,000h,000h,000h	; 5606  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 5616  ................

; ----------------------------------------------------------------------
; DATOS sprites_agua_bandera: Tres sprites de 16x16: la bola que salpica (0x44
;   y 0x48) y la bandera (0x4C)
;   0x5626..0x5686  (96 bytes)
DATA_sprites_agua_bandera:
	defb 000h,000h,000h,000h,000h,000h,000h,031h,00bh,001h,000h,000h,000h,000h,000h,000h	; 5626  .......1........
	defb 000h,000h,000h,000h,000h,000h,000h,08ch,0d0h,080h,000h,000h,000h,000h,000h,000h	; 5636  ................
	defb 000h,000h,000h,000h,000h,000h,000h,020h,040h,001h,000h,000h,000h,000h,000h,000h	; 5646  ....... @.......
	defb 000h,000h,000h,000h,000h,000h,000h,004h,002h,080h,000h,000h,000h,000h,000h,000h	; 5656  ................
	defb 001h,001h,001h,001h,001h,001h,001h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 5666  ................
	defb 080h,0c0h,0e0h,0c0h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 5676  ................

; ======================================================================
; CODIGO 0x5686..0x573c  (182 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== LOS MANDOS =====
; ----------------------------------------------------------------------
lee_mando:		; Elige el mando con E en el registro 15 del PSG y lee el 14; HL = 0xE009
	call 00093h		;5686   ; BIOS WRTPSG - Writes data to PSG-register
	ld a,00eh		;5689   ; el registro 14: el mando
	call 00096h		;568b   ; BIOS RDPSG - Reads value from PSG-register
	ld hl,0e009h		;568e   ; 0xE009: el mando leido del PSG
	ret			;5691
lee_mandos:		; Los dos mandos y el teclado a 0xE007 (direccion) y 0xE008 (botones); de paso gasta un numero al azar y hace parpadear el rotulo del que tira
	ld a,00fh		;5692   ; el registro 15
	ld e,08fh		;5694   ; el mando 1
	ld hl,0e09fh		;5696   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	bit 1,(hl)		;5699   ; quien tira
	push af			;569b
	jr z,mandos_lee		;569c   ; el 1
	ld e,0cfh		;569e   ; el mando 2
mandos_lee:		; El suyo
	call lee_mando		;56a0
	ld (hl),a			;56a3
	ld a,(0e0a9h)		;56a4   ; 0xE0A9: 0 en los menus: valen los dos mandos a la vez
	and a			;56a7
	jr nz,mandos_teclado		;56a8   ; en la partida, solo el suyo
	pop af			;56aa
	ld a,00fh		;56ab   ; en los menus, tambien el otro
	ld e,08fh		;56ad
	jr nz,mandos_los_dos		;56af   ; el que falta
	ld e,0cfh		;56b1
mandos_los_dos:		; Los dos a la vez: a nivel bajo, basta con el `and`
	call lee_mando		;56b3
	and (hl)			;56b6
	ld (hl),a			;56b7
	push af			;56b8
mandos_teclado:		; Las filas 5 y 8 del teclado
	pop af			;56b9
	ld a,005h		;56ba   ; la fila 5
	call 00141h		;56bc   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	ld (0e00ah),a		;56bf   ; 0xE00A: fila 5 del teclado (Z y X)
	ld a,008h		;56c2   ; la fila 8
	call 00141h		;56c4   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	ld (0e00bh),a		;56c7   ; 0xE00B: fila 8 del teclado (cursores y espacio)
	rlca			;56ca   ; el bit 7: derecha
	rl c		;56cb   ; al byte C
	rlca			;56cd   ; abajo
	rlca			;56ce   ; arriba
	rlca			;56cf   ; izquierda
	rl c		;56d0   ; al byte C
	rrca			;56d2   ; abajo y arriba, a los bits 1 y 0
	and 003h		;56d3
	sla c		;56d5   ; izquierda y derecha, a los bits 2 y 3
	sla c		;56d7
	add a,c			;56d9   ; en el mismo orden que el mando
	and (hl)			;56da   ; el mando o las teclas
	and 00fh		;56db   ; los cuatro bits
	ld hl,0573ch		;56dd   ; la tabla de los rumbos
	add a,l			;56e0
	ld l,a			;56e1
	jr nc,mandos_rumbo		;56e2
	inc h			;56e4
mandos_rumbo:		; El rumbo, 0 a 8
	ld a,(hl)			;56e5
	ld (0e007h),a		;56e6   ; 0xE007: direccion pedida: 0 derecha, 2 arriba, 4 izquierda, 6 abajo, impares en diagonal, 8 ninguna
	ld a,(0e00ah)		;56e9   ; la Z
	rlca			;56ec   ; al bit 0
	ld hl,0e00bh		;56ed   ; 0xE00B: fila 8 del teclado (cursores y espacio)
	and (hl)			;56f0   ; junto con el espacio
	or 0feh		;56f1   ; el boton 1
	ld c,a			;56f3
	ld a,(0e00ah)		;56f4   ; la X
	or 0dfh		;56f7   ; en el bit 5, como el boton 2 del mando
	ld hl,0e009h		;56f9   ; 0xE009: el mando leido del PSG
	and (hl)			;56fc   ; los dos botones del mando
	rrca			;56fd   ; a los bits 0 y 1
	rrca			;56fe
	rrca			;56ff
	rrca			;5700
	and c			;5701
	cpl			;5702   ; a 1, apretado
	and 003h		;5703
	ld (0e008h),a		;5705   ; 0xE008: botones: bit 0 el 1 (espacio, Z, A), bit 1 el 2 (X, B)
	push hl			;5708
	push af			;5709
	call azar		;570a   ; el azar avanza con cada lectura
parpadeo:		; El rotulo 1P o 2P del que tira
	ld hl,0e0adh		;570d   ; 0xE0AD: parpadeo del rotulo del jugador: bit 0 encendido, bit 1 borrado
	bit 0,(hl)		;5710   ; el bit 0
	jr z,parpadeo_fin		;5712   ; no parpadea
	ld de,(0e0aeh)		;5714   ; 0xE0AE: cuenta del parpadeo
	dec de			;5718
	ld (0e0aeh),de		;5719   ; 0xE0AE: cuenta del parpadeo
	ld a,d			;571d
	or e			;571e
	jr nz,parpadeo_fin		;571f   ; aun no toca
	ld de,(0e0b0h)		;5721   ; otra vuelta
	ld (0e0aeh),de		;5725   ; 0xE0AE: cuenta del parpadeo
	bit 1,(hl)		;5729   ; el bit 1
	jr z,parpadeo_pone		;572b   ; estaba puesto
	res 1,(hl)		;572d
	call borra_rotulo		;572f   ; se borra
	jr parpadeo		;5732
parpadeo_pone:		; Se pinta otra vez
	set 1,(hl)		;5734
	call pinta_rotulos		;5736
parpadeo_fin:		; Sale con Z si no hay boton
	pop af			;5739
	pop hl			;573a
	ret			;573b

; ----------------------------------------------------------------------
; DATOS tabla_rumbos: El rumbo de cada combinacion de cursores: 0 derecha, 2
;   arriba, 4 izquierda, 6 abajo, 8 ninguno
;   0x573c..0x574c  (16 bytes)
DATA_tabla_rumbos:
	defb 008h,006h,002h,008h,000h,007h,001h,000h	; 573c  ........
	defb 004h,005h,003h,004h,008h,006h,002h,008h	; 5744  ........

; ----------------------------------------------------------------------
; DATOS dibujos_efecto: Los seis dibujos del efecto: dos a la izquierda,
;   recto, dos a la derecha y hacia atras
;   0x574c..0x577c  (48 bytes)
DATA_dibujos_efecto:
	defb 000h,020h,040h,0f0h,048h,024h,002h,002h	; 574c  . @.H$..
	defb 000h,078h,060h,050h,048h,008h,004h,004h	; 5754  .x`PH...
	defb 000h,010h,038h,054h,010h,010h,010h,010h	; 575c  ..8T....
	defb 000h,01fh,006h,00ah,012h,010h,020h,020h	; 5764  ......  
	defb 000h,004h,002h,00fh,012h,024h,040h,040h	; 576c  .....$@@
	defb 000h,018h,018h,018h,07eh,03ch,018h,000h	; 5774  ....~<..

; ======================================================================
; CODIGO 0x577c..0x5c25  (1193 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== EL GOLPE =====
; ----------------------------------------------------------------------
desvia:		; La direccion de la bola, un poco al azar: entre -B/2 y +B/2
	push bc			;577c
	call azar_16		;577d   ; un numero al azar
	pop af			;5780
	push af			;5781
	call divide		;5782   ; entre B: interesa el resto
	pop bc			;5785
	srl b		;5786   ; la mitad de B
	sub b			;5788
	ld b,a			;5789
	ld a,(0e059h)		;578a   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
	add a,b			;578d
	jp p,desvia_arriba		;578e   ; no se pasa por abajo
desvia_da_la_vuelta:		; Mas 76
	add a,04ch		;5791
	jr desvia_guarda		;5793
desvia_arriba:		; El 0 no existe
	jr z,desvia_da_la_vuelta		;5795
	cp 04dh		;5797   ; se pasa de 76
	jr c,desvia_guarda		;5799
	sub 04ch		;579b   ; menos 76
desvia_guarda:		; La direccion y su angulo
	ld (0e059h),a		;579d   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
	call parte_direccion		;57a0
	ret			;57a3
golpe:		; Un golpe en el campo: fuerza, terreno, vuelo, viento, arboles, agua, bunkers y fuera de limites
	ld hl,(0e056h)		;57a4   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ld (0e072h),hl		;57a7   ; 0xE072: la bola antes del golpe (fila, columna), por si hay que volver
	ld a,(0e05fh)		;57aa   ; 0xE05F: la fuerza elegida: 0 a 120 (mientras se elige, la fila de la barra)
	sub 040h		;57ad   ; la barra va de la fila 64 a la 184
	ld b,a			;57af
	ld a,078h		;57b0   ; 0 abajo, 120 arriba
	sub b			;57b2
	ld (0e05fh),a		;57b3   ; 0xE05F: la fuerza elegida: 0 a 120 (mientras se elige, la fila de la barra)
	ld a,(0e06ah)		;57b6   ; 0xE06A: donde esta la bola: 1 bunker, 2 agua, 3 calle, 4 rough, 5 tronco, 6 copa, 7 salida o green, 8 negro
	cp 004h		;57b9   ; el rough
	jr nz,golpe_alcance		;57bb   ; no esta en el rough
	ld b,003h		;57bd   ; en el rough el efecto lo pone el azar
	ld a,(0e055h)		;57bf   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	cp 00bh		;57c2   ; del W5 en adelante
	jr c,golpe_rough		;57c4   ; los demas
	inc b			;57c6   ; con las maderas, cinco posibilidades
	inc b			;57c7
	push bc			;57c8
	call azar_16		;57c9   ; un numero al azar
	pop af			;57cc
	call divide		;57cd   ; de 0 a 4
	dec a			;57d0   ; de -2 a 2
	dec a			;57d1
	jr golpe_efecto		;57d2
golpe_rough:		; Con los demas, tres: de -1 a 1
	push bc			;57d4
	call azar_16		;57d5
	pop af			;57d8
	call divide		;57d9   ; de 0 a 2
	dec a			;57dc
golpe_efecto:		; Sobre el recto, que es el 3
	push af			;57dd
	ld a,003h		;57de
	pop bc			;57e0
	add a,b			;57e1
	ld (0e090h),a		;57e2   ; 0xE090: el efecto: 1 y 2 a la izquierda, 3 recto, 4 y 5 a la derecha, 6 hacia atras
golpe_alcance:		; Lo que manda el palo, por la fuerza
	ld a,(0e055h)		;57e5   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	ld b,a			;57e8
	ld hl,l5c24h		;57e9   ; la tabla empieza en 0x5C25
alcance_busca:		; La de este palo
	inc hl			;57ec
	djnz alcance_busca		;57ed
	ld a,(hl)			;57ef   ; a E
	ld e,a			;57f0
	ld a,(0e05fh)		;57f1   ; 0xE05F: la fuerza elegida: 0 a 120 (mientras se elige, la fila de la barra)
	ld h,a			;57f4
	call multiplica		;57f5   ; por la fuerza
	ld a,078h		;57f8   ; entre 120
	call divide		;57fa
	ld h,l			;57fd   ; a H
	call pasos_del_angulo		;57fe   ; de puntos a pasos, segun el angulo
	ld a,(0e06ah)		;5801   ; 0xE06A: donde esta la bola: 1 bunker, 2 agua, 3 calle, 4 rough, 5 tronco, 6 copa, 7 salida o green, 8 negro
	cp 001h		;5804   ; un bunker
	jp nz,golpe_azar		;5806
	ld b,005h		;5809   ; en el bunker la direccion baila: -2 a 2
	call desvia		;580b
	ld a,(0e055h)		;580e   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	cp 002h		;5811   ; el SW
	jr z,golpe_azar		;5813   ; no pierde nada
	cp 003h		;5815   ; ni el PW
	jr z,golpe_azar		;5817
	sla a		;5819   ; los demas: el doble del numero del palo
	push af			;581b   ; para luego
	ld a,(0e067h)		;581c   ; 0xE067: los pasos del golpe
	ld b,a			;581f   ; tres cuartas partes de los pasos
	srl b		;5820   ; un octavo
	srl b		;5822
	srl b		;5824
	sub b			;5826   ; dos veces
	sub b			;5827
	ld (0e067h),a		;5828   ; 0xE067: los pasos del golpe
	ld hl,(0e056h)		;582b   ; 0xE056: fila de la bola (y la columna en 0xE057)
	push hl			;582e   ; guarda la bola
	call dibuja_flecha		;582f
	call sentido		;5832   ; hacia donde va
	ld c,000h		;5835   ; cuantos pasos hay hasta el borde
golpe_bunker:		; Hasta salir del gris
	call avanza		;5837
	jr z,golpe_bunker		;583a   ; sigue en el bunker
	pop hl			;583c
	ld (0e056h),hl		;583d   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ld a,007h		;5840   ; siete pasos
	cp c			;5842
	jr c,golpe_bunker_lejos		;5843   ; hay sitio
	ld b,009h		;5845   ; pegado al borde: la direccion baila mas, -4 a 4
	call desvia		;5847
	pop bc			;584a
	sla b		;584b   ; y el doble de posibilidades de fallar
	jr golpe_fallo		;584d
golpe_bunker_lejos:		; Baila otra vez, -2 a 2
	ld b,005h		;584f
	call desvia		;5851
	pop bc			;5854
golpe_fallo:		; Un numero de 0 a 255 contra el doble del palo, o el cuadruple
	push bc			;5855
	call azar		;5856
	pop bc			;5859
	cp b			;585a   ; mas grande: sale bien
	jr nc,golpe_azar		;585b
	ld hl,0e067h		;585d   ; fallo: la mitad de los pasos
	srl (hl)		;5860
golpe_azar:		; Entre el 91 y el 100 por cien, al azar
	call azar_16		;5862
	ld a,00ah		;5865
	call divide		;5867   ; de 0 a 9
	add a,05bh		;586a   ; 91 mas
	ld e,a			;586c
	ld a,(0e067h)		;586d   ; 0xE067: los pasos del golpe
	ld h,a			;5870
	call multiplica		;5871   ; por los pasos
	ld a,064h		;5874   ; entre cien
	call divide		;5876
	ld a,l			;5879
	ld (0e067h),a		;587a   ; 0xE067: los pasos del golpe
	call sentido		;587d   ; hacia donde va
	call hace_pasos		;5880   ; los pasos, uno a uno
	call alturas		;5883   ; las alturas
	call altura_palo		;5886   ; la altura del palo
	ld a,(0e067h)		;5889   ; 0xE067: los pasos del golpe
	ld h,0e8h		;588c   ; 0xE800 y los pasos: el final de las alturas
	ld l,a			;588e
	ld c,0ffh		;588f   ; cuenta los del final a ras de suelo
golpe_rueda:		; Hacia atras
	ld a,(hl)			;5891
	dec hl			;5892
	inc c			;5893
	and a			;5894   ; en el suelo
	jr z,golpe_rueda		;5895
	cp 0ffh		;5897   ; o parado
	jr z,golpe_rueda		;5899
	ld a,c			;589b   ; eso es lo que rueda
	ld (0e095h),a		;589c   ; 0xE095: pasos que rueda la bola al final
	ld a,(0e055h)		;589f   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	cp 00bh		;58a2   ; las maderas ruedan todo
	jr nc,golpe_recto		;58a4
	cp 001h		;58a6   ; el putter tambien
	jr z,golpe_recto		;58a8
	cp 003h		;58aa   ; y el PW
	jr z,golpe_recto		;58ac
	ld b,a			;58ae
	ld a,00bh		;58af   ; los demas ruedan menos cuanto mas alto es el palo
	sub b			;58b1
	ld h,a			;58b2
	ld a,(0e095h)		;58b3   ; 0xE095: pasos que rueda la bola al final
	ld e,a			;58b6
	call multiplica		;58b7   ; por 11 menos el palo
	ld a,00ch		;58ba   ; entre 12
	call divide		;58bc
	ld a,l			;58bf
	and a			;58c0   ; nada que quitar
	jr z,golpe_recto		;58c1
	ld (0e095h),a		;58c3   ; 0xE095: pasos que rueda la bola al final
	ld b,a			;58c6
	ld a,(0e067h)		;58c7   ; 0xE067: los pasos del golpe
	ld h,0e8h		;58ca
	ld l,a			;58cc
	ld a,(0e090h)		;58cd   ; 0xE090: el efecto: 1 y 2 a la izquierda, 3 recto, 4 y 5 a la derecha, 6 hacia atras
	cp 006h		;58d0   ; con el efecto hacia atras
	jr nz,golpe_frena		;58d2
	ld a,003h		;58d4   ; no hay que desviarla
	ld (0e090h),a		;58d6   ; 0xE090: el efecto: 1 y 2 a la izquierda, 3 recto, 4 y 5 a la derecha, 6 hacia atras
	ld a,0feh		;58d9   ; esos pasos los hace al reves
	jr golpe_frena_paso		;58db
golpe_frena:		; Y sin el, se queda quieta
	ld a,0ffh		;58dd
golpe_frena_paso:		; Los ultimos pasos
	ld (hl),a			;58df
	dec hl			;58e0
	djnz golpe_frena_paso		;58e1   ; todos
golpe_recto:		; El efecto hacia atras no desvia
	ld a,(0e090h)		;58e3   ; 0xE090: el efecto: 1 y 2 a la izquierda, 3 recto, 4 y 5 a la derecha, 6 hacia atras
	cp 006h		;58e6
	jr nz,golpe_sale		;58e8
	ld a,003h		;58ea
	ld (0e090h),a		;58ec   ; 0xE090: el efecto: 1 y 2 a la izquierda, 3 recto, 4 y 5 a la derecha, 6 hacia atras
golpe_sale:		; Empieza a moverse
	xor a			;58ef
	ld (0e08dh),a		;58f0   ; 0xE08D: 1 si la bola ya ha rebotado en un arbol
	ld ix,0e600h		;58f3   ; los pasos en columnas
	ld iy,0e700h		;58f7   ; y en filas
	ld hl,0e801h		;58fb   ; la altura del primero
	ld a,(0e067h)		;58fe   ; 0xE067: los pasos del golpe
	and a			;5901
	jr nz,golpe_pasos		;5902   ; por lo menos un paso
	inc a			;5904
golpe_pasos:		; Los pasos, a B
	ld b,a			;5905
paso:		; Un paso de la bola: mover, pintar, arboles, suelo y bordes
	push bc			;5906
	ld a,(hl)			;5907   ; la altura
	cp 0ffh		;5908   ; quieta
	jr z,paso_espera		;590a
	cp 0feh		;590c   ; hacia atras
	jr nz,paso_adelante		;590e
	ld a,(0e057h)		;5910   ; 0xE057: columna de la bola
	ld b,a			;5913
	ld a,(ix+000h)		;5914   ; lo que tocaba en columnas
	neg		;5917   ; al reves
	add a,b			;5919
	ld (0e057h),a		;591a   ; 0xE057: columna de la bola
	ld a,(0e056h)		;591d   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ld b,a			;5920
	ld a,(iy+000h)		;5921   ; y en filas
	neg		;5924
	add a,b			;5926
	ld (0e056h),a		;5927   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ld (hl),000h		;592a   ; por el suelo
	push hl			;592c
	ld b,00ah		;592d   ; y mas despacio
	call espera		;592f
	pop hl			;5932
	jr paso_pinta		;5933
paso_adelante:		; En columnas
	ld a,(0e057h)		;5935   ; 0xE057: columna de la bola
	add a,(ix+000h)		;5938
	ld (0e057h),a		;593b   ; 0xE057: columna de la bola
	ld a,(0e056h)		;593e   ; 0xE056: fila de la bola (y la columna en 0xE057)
	add a,(iy+000h)		;5941   ; y en filas
	ld (0e056h),a		;5944   ; 0xE056: fila de la bola (y la columna en 0xE057)
paso_pinta:		; La bola y su sombra, y los arboles
	call pinta_bola_aire		;5947
	call paso_arboles		;594a
paso_espera:		; Cinco esperas: 26 pasos por segundo
	push hl			;594d
	ld b,005h		;594e
	call espera		;5950
	pop hl			;5953
	ld a,(0e055h)		;5954   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	cp 003h		;5957   ; el PW
	jr nz,paso_altura		;5959
	ld a,(0e067h)		;595b   ; 0xE067: los pasos del golpe
	cp 003h		;595e   ; con tres pasos o mas
	jr c,paso_altura		;5960
	ld a,l			;5962
	cp 003h		;5963   ; los tres primeros no tocan el suelo
	jr c,paso_aire		;5965
paso_altura:		; En el aire o en el suelo
	ld a,(hl)			;5967
	and a			;5968
	jr z,paso_suelo		;5969   ; en el suelo
paso_aire:		; Si pasa justo por el agujero a menos de ocho de altura, da en la bandera
	push hl			;596b
	ld a,(hl)			;596c
	ld c,a			;596d
	ld hl,0e06ch		;596e   ; 0xE06C: columna del hoyo
	ld a,(0e057h)		;5971   ; 0xE057: columna de la bola
	sub (hl)			;5974   ; la misma columna
	jr nz,paso_viento		;5975
	dec hl			;5977
	ld a,(0e056h)		;5978   ; 0xE056: fila de la bola (y la columna en 0xE057)
	sub (hl)			;597b   ; la misma fila
	jr nz,paso_viento		;597c
	ld a,c			;597e
	cp 008h		;597f   ; la altura
	jr nc,paso_viento		;5981
	push ix		;5983
	push iy		;5985
	push bc			;5987
	call rebota_suena		;5988   ; sale hacia cualquier lado
	pop bc			;598b
	pop iy		;598c
	pop ix		;598e
paso_viento:		; A la mitad del vuelo, el viento y el efecto
	pop hl			;5990
	push hl			;5991
	ld hl,0e08ch		;5992   ; 0xE08C: pasos que faltan para la mitad del vuelo, donde actuan el viento y el efecto
	dec (hl)			;5995
	call z,viento		;5996   ; una sola vez
	pop hl			;5999
	inc ix		;599a   ; el paso siguiente
	inc iy		;599c
	inc hl			;599e
	pop bc			;599f
	ld a,(0e057h)		;59a0   ; 0xE057: columna de la bola
	and a			;59a3   ; el borde izquierdo de la pantalla
	jr z,paso_borde		;59a4
	cp 0e0h		;59a6   ; el derecho
	jr z,paso_borde		;59a8
	ld a,(0e056h)		;59aa   ; 0xE056: fila de la bola (y la columna en 0xE057)
	cp 028h		;59ad   ; el de arriba
	jr z,paso_borde		;59af
	cp 0b7h		;59b1   ; el de abajo
paso_borde:		; Fuera
	jp z,fuera_de_limites		;59b3
	dec b			;59b6
	jp nz,paso		;59b7   ; otro paso
	ret			;59ba
paso_suelo:		; La bola toca el suelo: que hay debajo
	push hl			;59bb
	call mira_alrededor		;59bc   ; los ocho puntos de alrededor
	pop hl			;59bf
	ld a,(0e02dh)		;59c0   ; 0xE02D: los ocho puntos que rodean a la bola, un bit cada uno
	cp 0aah		;59c3   ; a cuadritos: fuera de limites
	jr nz,paso_suelo_2		;59c5
paso_fuera:		; Fuera de limites
	pop bc			;59c7
	jp fuera_de_limites		;59c8
paso_suelo_2:		; La otra mitad de los cuadritos
	cp 055h		;59cb
	jr z,paso_fuera		;59cd
	ld a,(0e06ah)		;59cf   ; 0xE06A: donde esta la bola: 1 bunker, 2 agua, 3 calle, 4 rough, 5 tronco, 6 copa, 7 salida o green, 8 negro
	cp 001h		;59d2   ; un bunker
	jp nz,mira_agua		;59d4
	pop bc			;59d7
	ld a,004h		;59d8   ; suena
	call suena		;59da
	ret			;59dd   ; y ahi se queda
paso_arboles:		; Los arboles: el tronco para siempre; la copa, segun la altura
	ld d,(hl)			;59de
	push hl			;59df
	ld hl,(0e056h)		;59e0   ; 0xE056: fila de la bola (y la columna en 0xE057)
	push hl			;59e3
	ld a,(0e056h)		;59e4   ; 0xE056: fila de la bola (y la columna en 0xE057)
	sub d			;59e7   ; donde se ve la bola: su fila menos la altura
	ld (0e056h),a		;59e8   ; 0xE056: fila de la bola (y la columna en 0xE057)
	call mira_suelo		;59eb
	ld a,(0e06ah)		;59ee   ; 0xE06A: donde esta la bola: 1 bunker, 2 agua, 3 calle, 4 rough, 5 tronco, 6 copa, 7 salida o green, 8 negro
	cp 005h		;59f1   ; un tronco
	jr z,paso_da		;59f3
	cp 006h		;59f5   ; una copa
	jr nz,paso_arboles_fin		;59f7
	ld a,d			;59f9
	cp 010h		;59fa   ; por encima de 16 pasa
	jr nc,paso_arboles_fin		;59fc
	cp 005h		;59fe   ; por debajo de 5 pasa por debajo, y no se ve
	jr c,paso_tapa		;5a00
paso_da:		; Y el suelo, tambien de arbol: ha dado
	pop hl			;5a02
	push hl			;5a03
	ld (0e056h),hl		;5a04   ; 0xE056: fila de la bola (y la columna en 0xE057)
	call mira_suelo		;5a07
	ld a,(0e06ah)		;5a0a   ; 0xE06A: donde esta la bola: 1 bunker, 2 agua, 3 calle, 4 rough, 5 tronco, 6 copa, 7 salida o green, 8 negro
	cp 005h		;5a0d   ; tronco
	jr z,paso_rebota		;5a0f
	cp 006h		;5a11   ; copa
	jr nz,paso_arboles_fin		;5a13
paso_rebota:		; Sale hacia cualquier lado
	call rebota		;5a15
paso_arboles_fin:		; La bola, como estaba
	pop hl			;5a18
	ld (0e056h),hl		;5a19   ; 0xE056: fila de la bola (y la columna en 0xE057)
	pop hl			;5a1c
	ret			;5a1d
paso_tapa:		; La bola, sin color: la tapa la copa
	xor a			;5a1e
	ld hl,03f03h		;5a1f   ; el color del sprite 0
	call 0004dh		;5a22   ; BIOS WRTVRM - Writes data in VRAM
	ld hl,03f0fh		;5a25   ; y el de la sombra
	call 0004dh		;5a28   ; BIOS WRTVRM - Writes data in VRAM
	jr paso_arboles_fin		;5a2b

; ----------------------------------------------------------------------
; ===== AGUA, FUERA DE LIMITES Y BUNKER =====
; ----------------------------------------------------------------------
bota_en_el_agua:		; Con el W1, la bola puede botar en el agua y seguir
	ld a,(0e091h)		;5a2d   ; 0xE091: aviso entre rutinas: con boton 2 se vuelve atras; en el agua, ya ha botado; en el green, puede saltar
	and a			;5a30
	jr nz,al_agua		;5a31   ; ya ha botado una vez
	ld a,(0e05fh)		;5a33   ; 0xE05F: la fuerza elegida: 0 a 120 (mientras se elige, la fila de la barra)
	cp 074h		;5a36   ; la fuerza, 116 o mas de 120
	jr c,al_agua		;5a38
	push hl			;5a3a
	call azar		;5a3b   ; un numero de 0 a 255
	pop hl			;5a3e
	cp 03ch		;5a3f   ; menos de 60: una de cada cuatro veces
	jr nc,al_agua		;5a41
	xor a			;5a43   ; la bola otra vez pequena
	ld (0e058h),a		;5a44   ; 0xE058: dibujo de la bola: el tamano segun la altura
	inc a			;5a47
	ld (0e091h),a		;5a48   ; 0xE091: aviso entre rutinas: con boton 2 se vuelve atras; en el agua, ya ha botado; en el green, puede saltar
	push hl			;5a4b
	ld b,005h		;5a4c   ; un momento
	call espera		;5a4e
	ld a,004h		;5a51   ; suena como en la arena
	call suena		;5a53
	pop hl			;5a56
	jp paso_aire		;5a57   ; y sigue el vuelo
mira_agua:		; El agua
	cp 002h		;5a5a
	jp nz,paso_aire		;5a5c
	ld a,040h		;5a5f   ; sin sombra
	ld (0ee0eh),a		;5a61   ; 0xEE0E: dibujo de la sombra
	ld a,044h		;5a64   ; salpica
	ld (0e058h),a		;5a66   ; 0xE058: dibujo de la bola: el tamano segun la altura
	call pinta_bola		;5a69
	ld a,(0e055h)		;5a6c   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	cp 00dh		;5a6f   ; el W1
	jp z,bota_en_el_agua		;5a71
al_agua:		; Se hunde: sonido, mensaje, un golpe mas y a sacarla
	ld a,002h		;5a74
	call suena		;5a76   ; suena
	ld b,03ch		;5a79   ; un momento
	call espera		;5a7b
	ld a,048h		;5a7e   ; la segunda salpicadura
	call salpica		;5a80
	ld a,040h		;5a83   ; y nada
	call salpica		;5a85
	ld hl,05eedh		;5a88   ; INTO WATERHAZARD
	call mensaje		;5a8b
	ld hl,05efeh		;5a8e   ; PENALTY
	call mensaje		;5a91
	xor a			;5a94
	ld (0e058h),a		;5a95   ; 0xE058: dibujo de la bola: el tamano segun la altura
	call saca_del_agua		;5a98   ; se busca por donde sacarla
	ld a,(0e071h)		;5a9b   ; 0xE071: golpes de este hoyo del jugador que tira
	inc a			;5a9e   ; un golpe mas
	ld (0e071h),a		;5a9f   ; 0xE071: golpes de este hoyo del jugador que tira
	xor a			;5aa2
	ld (0e058h),a		;5aa3   ; 0xE058: dibujo de la bola: el tamano segun la altura
	pop bc			;5aa6   ; fuera del bucle de los pasos
	call pinta_bola		;5aa7
	ret			;5aaa
salpica:		; Un dibujo de la salpicadura
	ld (0e058h),a		;5aab   ; 0xE058: dibujo de la bola: el tamano segun la altura
	call pinta_bola		;5aae
	ld b,03ch		;5ab1   ; un momento
	jr mensaje_espera		;5ab3
mensaje:		; Un mensaje, y casi dos segundos
	call pinta_mensaje		;5ab5
	ld b,0f0h		;5ab8
mensaje_espera:		; Espera
	call espera		;5aba
	ret			;5abd
saca_del_agua:		; Prueba 38 direcciones y se lleva la bola por la que antes sale del agua
	call propone		;5abe   ; hacia donde esta el hoyo
	ld a,(0e05ah)		;5ac1   ; 0xE05A: direccion a la que apunta el jugador, 1 a 76
	add a,013h		;5ac4   ; y desde ahi, un cuarto de vuelta
	cp 04dh		;5ac6   ; se pasa de 76
	jr c,saca_empieza		;5ac8
	sub 04ch		;5aca   ; menos 76
saca_empieza:		; La menor cuenta, 255
	ld (0e059h),a		;5acc   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
	ld c,0ffh		;5acf
	ld b,026h		;5ad1   ; media vuelta
saca_direccion:		; Una direccion
	push bc			;5ad3
	ld hl,(0e056h)		;5ad4   ; 0xE056: fila de la bola (y la columna en 0xE057)
	push hl			;5ad7
	xor a			;5ad8   ; los pasos, a cero
	ld (0e07bh),a		;5ad9   ; 0xE07B: contador de uso general: matas del borde, pasos hasta salir del agua, sumas de la tarjeta, bola en el agujero
	ld (0e091h),a		;5adc   ; sin pintar
	call saca_mueve		;5adf   ; hasta salir
	pop hl			;5ae2
	ld (0e056h),hl		;5ae3   ; 0xE056: fila de la bola (y la columna en 0xE057)
	pop bc			;5ae6
	ld a,(0e07bh)		;5ae7   ; 0xE07B: contador de uso general: matas del borde, pasos hasta salir del agua, sumas de la tarjeta, bola en el agujero
	cp c			;5aea   ; no es mejor
	jr nc,saca_siguiente		;5aeb
	ld c,a			;5aed
	ld a,(0e059h)		;5aee   ; esta es la mejor
	ld (0e05ah),a		;5af1   ; 0xE05A: direccion a la que apunta el jugador, 1 a 76
saca_siguiente:		; La direccion de al lado
	ld a,(0e059h)		;5af4   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
	inc a			;5af7
	cp 04dh		;5af8   ; se pasa de 76
	jr nz,saca_sigue		;5afa
	sub 04ch		;5afc   ; menos 76
saca_sigue:		; Todas
	ld (0e059h),a		;5afe   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
	djnz saca_direccion		;5b01
	ld a,(0e05ah)		;5b03   ; la mejor
	ld (0e059h),a		;5b06   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
	ld (0e091h),a		;5b09   ; y ahora pintando
	call saca_mueve		;5b0c
	call borra_mensaje		;5b0f   ; quita el mensaje
	ret			;5b12
saca_mueve:		; Mueve la bola en esa direccion hasta que no haya agua ni arbol
	call parte_direccion		;5b13
	call sentido		;5b16
	call hace_pasos		;5b19   ; los pasos
	ld ix,0e600h		;5b1c   ; 0xE600: los pasos del golpe en columnas
	ld iy,0e700h		;5b20   ; 0xE700: los pasos del golpe en filas
saca_paso:		; Un paso
	ld a,(0e057h)		;5b24   ; 0xE057: columna de la bola
	add a,(ix+000h)		;5b27
	ld (0e057h),a		;5b2a   ; 0xE057: columna de la bola
	ld a,(0e056h)		;5b2d   ; 0xE056: fila de la bola (y la columna en 0xE057)
	add a,(iy+000h)		;5b30
	ld (0e056h),a		;5b33   ; 0xE056: fila de la bola (y la columna en 0xE057)
	inc ix		;5b36   ; el siguiente
	inc iy		;5b38
	ld a,(0e091h)		;5b3a   ; 0xE091: aviso entre rutinas: con boton 2 se vuelve atras; en el agua, ya ha botado; en el green, puede saltar
	and a			;5b3d
	jr z,saca_mira		;5b3e   ; no se pinta
	call pinta_bola		;5b40
	ld b,005h		;5b43   ; un momento
	call espera		;5b45
saca_mira:		; Donde ha caido
	call mira_suelo		;5b48
	ld hl,0e07bh		;5b4b   ; 0xE07B: contador de uso general: matas del borde, pasos hasta salir del agua, sumas de la tarjeta, bola en el agujero
	inc (hl)			;5b4e
	ld a,(0e06ah)		;5b4f   ; 0xE06A: donde esta la bola: 1 bunker, 2 agua, 3 calle, 4 rough, 5 tronco, 6 copa, 7 salida o green, 8 negro
	cp 002h		;5b52   ; agua
	jr z,saca_paso		;5b54
	cp 005h		;5b56   ; un tronco
	jr z,saca_paso		;5b58
	cp 006h		;5b5a   ; una copa
	jr z,saca_paso		;5b5c
	ret			;5b5e
fuera_de_limites:		; OB. PENALTY +1: un golpe mas y la bola vuelve a donde estaba
	ld hl,05f0fh		;5b5f
	call pinta_mensaje		;5b62
	ld b,0f0h		;5b65   ; casi dos segundos
	call espera		;5b67
	ld hl,0e071h		;5b6a   ; 0xE071: golpes de este hoyo del jugador que tira
	ld a,(hl)			;5b6d
	inc a			;5b6e   ; un golpe mas
	ld (hl),a			;5b6f
	ld hl,(0e072h)		;5b70   ; 0xE072: la bola antes del golpe (fila, columna), por si hay que volver
	ld (0e056h),hl		;5b73   ; donde estaba
	ld (0ee0ch),hl		;5b76   ; 0xEE0C: sprite 3: la sombra
	ld a,(0e0b2h)		;5b79   ; 0xE0B2: donde estaba la bola antes del golpe
	ld (0e06ah),a		;5b7c   ; 0xE06A: donde esta la bola: 1 bunker, 2 agua, 3 calle, 4 rough, 5 tronco, 6 copa, 7 salida o green, 8 negro
	call borra_mensaje		;5b7f   ; quita el mensaje
	ret			;5b82
bunker_lejos_del_borde:		; La bola ha caido en un bunker: si esta a menos de tres pasos del borde, la separa
	ld b,04ch		;5b83   ; las 76 direcciones
	ld a,001h		;5b85
	ld (0e059h),a		;5b87   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
	neg		;5b8a   ; la menor, 255
	ld (0e07ah),a		;5b8c   ; 0xE07A: la salida mas corta del bunker, en pasos
	ld ix,0ea00h		;5b8f   ; los pasos de cada una
bunker_direccion:		; Una direccion
	push bc			;5b93
	push ix		;5b94
	call dibuja_flecha		;5b96
	call sentido		;5b99
	pop ix		;5b9c
	ld c,000h		;5b9e   ; los pasos
	ld hl,(0e056h)		;5ba0   ; 0xE056: fila de la bola (y la columna en 0xE057)
	push hl			;5ba3
bunker_paso:		; Hasta salir
	call avanza		;5ba4
	jr z,bunker_paso		;5ba7   ; sigue dentro
	ld (ix+000h),c		;5ba9
	inc ix		;5bac
	ld a,c			;5bae
	ld hl,0e07ah		;5baf   ; 0xE07A: la salida mas corta del bunker, en pasos
	cp (hl)			;5bb2
	jr nc,bunker_siguiente		;5bb3   ; no es la menor
	ld (hl),a			;5bb5
	ld a,(0e059h)		;5bb6   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
	ld (0e078h),a		;5bb9   ; 0xE078: direccion con la salida mas corta del bunker (no se vuelve a leer)
bunker_siguiente:		; Todas
	pop hl			;5bbc
	ld (0e056h),hl		;5bbd   ; 0xE056: fila de la bola (y la columna en 0xE057)
	pop bc			;5bc0
	ld hl,0e059h		;5bc1   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
	inc (hl)			;5bc4
	djnz bunker_direccion		;5bc5
	ld a,001h		;5bc7   ; sigue en el bunker
	ld (0e06ah),a		;5bc9   ; 0xE06A: donde esta la bola: 1 bunker, 2 agua, 3 calle, 4 rough, 5 tronco, 6 copa, 7 salida o green, 8 negro
	ld a,(0e07ah)		;5bcc   ; 0xE07A: la salida mas corta del bunker, en pasos
	cp 003h		;5bcf   ; tres pasos o mas: esta bien
	ret nc			;5bd1
	ld b,04ch		;5bd2   ; busca la salida mas larga
	xor a			;5bd4
bunker_maximo:		; Desde la ultima hacia atras
	ld c,(ix-001h)		;5bd5
	cp c			;5bd8
	jr nc,bunker_maximo_sigue		;5bd9   ; no es mayor
	ld a,c			;5bdb
	ld d,b			;5bdc   ; esta
bunker_maximo_sigue:		; La anterior
	dec ix		;5bdd
	djnz bunker_maximo		;5bdf
	ld a,d			;5be1
	ld (0e059h),a		;5be2   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
	call dibuja_flecha		;5be5   ; hacia alla
	call sentido		;5be8
	xor a			;5beb
	ld (0ee0fh),a		;5bec   ; sin sombra
	ld b,003h		;5bef   ; tres pasos
bunker_separa:		; Un paso
	push bc			;5bf1
	call avanza		;5bf2
	call pinta_bola		;5bf5
	ld b,01eh		;5bf8   ; despacio
	call espera		;5bfa
	pop bc			;5bfd
	djnz bunker_separa		;5bfe
	ret			;5c00
avanza:		; Un paso en la direccion de la bola y que hay ahi; C cuenta los pasos y sale con Z si es bunker
	ld a,(0e057h)		;5c01   ; 0xE057: columna de la bola
	ld hl,0e063h		;5c04   ; 0xE063: -1, 0 o 1: hacia donde va en columnas
	add a,(hl)			;5c07
	ld (0e057h),a		;5c08   ; 0xE057: columna de la bola
	ld a,(0e056h)		;5c0b   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ld hl,0e064h		;5c0e   ; 0xE064: -1, 0 o 1: hacia donde va en filas (en las lineas, el sentido)
	add a,(hl)			;5c11
	ld (0e056h),a		;5c12   ; 0xE056: fila de la bola (y la columna en 0xE057)
	push bc			;5c15
	push ix		;5c16
	call mira_suelo		;5c18
	pop ix		;5c1b
	pop bc			;5c1d
	inc c			;5c1e
	ld a,(0e06ah)		;5c1f   ; 0xE06A: donde esta la bola: 1 bunker, 2 agua, 3 calle, 4 rough, 5 tronco, 6 copa, 7 salida o green, 8 negro
	cp 001h		;5c22
L_5C24:
	ret			;5c24

; ----------------------------------------------------------------------
; DATOS alcance_palos: Lo que manda cada palo con toda la fuerza, en puntos:
;   PT 14, SW 29, PW 27, hierros 45 a 73, W5 86, W3 95, W1 105
;   0x5c25..0x5c32  (13 bytes)
DATA_alcance_palos:
	defb 00eh,01dh,01bh,02dh,032h,037h,03bh,040h,044h,049h,056h,05fh,069h	; 5c25  ...-27;@DIV_i

; ----------------------------------------------------------------------
; DATOS coseno: Los pasos que valen 255 puntos en cada angulo, del 1 al 19:
;   255 en horizontal y vertical, 180 en diagonal
;   0x5c32..0x5c45  (19 bytes)
DATA_coseno:
	defb 0ffh,0feh,0fbh,0f6h,0efh,0e7h,0ddh,0d1h,0c3h,0b4h,0c3h,0d1h,0ddh,0e7h,0efh,0f6h	; 5c32  ................
	defb 0fbh,0feh,0ffh	; 5c42

; ----------------------------------------------------------------------
; DATOS altura_palos: La altura de cada palo, en 56avos: PT 0, SW 255, PW 50,
;   hierros 153 a 88, W5 74, W3 66, W1 56
;   0x5c45..0x5c52  (13 bytes)
DATA_altura_palos:
	defb 000h,0ffh,032h,099h,08ch,07ch,072h,068h,060h,058h,04ah,042h,038h	; 5c45  ..2..|rh`XJB8

; ======================================================================
; CODIGO 0x5c52..0x5ca8  (86 bytes)
; ======================================================================


altura_palo:		; Las alturas, por la del palo y entre 56
	ld a,(0e055h)		;5c52   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	ld hl,05c44h		;5c55   ; la tabla empieza en 0x5C45
	ld b,a			;5c58
altura_busca:		; La de este palo
	inc hl			;5c59
	djnz altura_busca		;5c5a
	ld a,(hl)			;5c5c
	ld c,a			;5c5d
	ld b,000h		;5c5e   ; 256 pasos
	ld ix,0e800h		;5c60   ; 0xE800: las alturas de cada paso (0xFF quieta, 0xFE hacia atras)
altura_paso:		; Una altura
	ld h,(ix+000h)		;5c64
	ld a,h			;5c67
	cp 0feh		;5c68   ; quieta o hacia atras: no se toca
	jr nc,altura_sigue		;5c6a
	ld e,c			;5c6c
	push bc			;5c6d
	call multiplica		;5c6e   ; por la del palo
	ld a,038h		;5c71   ; entre 56
	call divide		;5c73
	ld a,l			;5c76
	ld (ix+000h),a		;5c77
	pop bc			;5c7a
altura_sigue:		; Otra
	inc ix		;5c7b
	djnz altura_paso		;5c7d
	ret			;5c7f
sentido:		; Del cuadrante, -1 o 1 en columnas y en filas; en horizontal o en vertical, 0
	ld a,(0e05bh)		;5c80   ; 0xE05B: cuadrante de la direccion, 1 a 4
	ld hl,05ca6h		;5c83   ; dos bytes por cuadrante
	ld b,a			;5c86
sentido_busca:		; El suyo
	inc hl			;5c87
	inc hl			;5c88
	djnz sentido_busca		;5c89
	ld a,(hl)			;5c8b
	ld (0e063h),a		;5c8c   ; 0xE063: -1, 0 o 1: hacia donde va en columnas
	inc hl			;5c8f
	ld a,(hl)			;5c90
	ld (0e064h),a		;5c91   ; 0xE064: -1, 0 o 1: hacia donde va en filas (en las lineas, el sentido)
	ld a,(0e05ch)		;5c94   ; 0xE05C: angulo dentro del cuadrante, 1 a 19 (1 horizontal, 19 vertical)
	cp 001h		;5c97   ; horizontal
	jr nz,sentido_vertical		;5c99
	xor a			;5c9b   ; sin filas
	ld (0e064h),a		;5c9c   ; 0xE064: -1, 0 o 1: hacia donde va en filas (en las lineas, el sentido)
sentido_vertical:		; Vertical
	cp 013h		;5c9f
	jr nz,L_5CA7		;5ca1
	xor a			;5ca3   ; sin columnas
	ld (0e063h),a		;5ca4   ; 0xE063: -1, 0 o 1: hacia donde va en columnas
L_5CA7:
	ret			;5ca7

; ----------------------------------------------------------------------
; DATOS sentido_cuadrante: Hacia donde se va en cada cuadrante: columnas y
;   filas, 0xFF es -1
;   0x5ca8..0x5cb0  (8 bytes)
DATA_sentido_cuadrante:
	defb 0ffh,0ffh	; 5ca8
	defb 001h,0ffh	; 5caa
	defb 001h,001h	; 5cac
	defb 0ffh,001h	; 5cae

; ======================================================================
; CODIGO 0x5cb0..0x5ddc  (300 bytes)
; ======================================================================


hace_pasos:		; Los 150 pasos del golpe: uno por punto en el eje largo, y en el otro cuando toca
	ld a,(0e05ch)		;5cb0   ; 0xE05C: angulo dentro del cuadrante, 1 a 19 (1 horizontal, 19 vertical)
	ld b,a			;5cb3
	ld hl,05ddch		;5cb4   ; las muestras, una tras otra
muestra_busca:		; Hasta el 0xFF que la separa
	ld a,(hl)			;5cb7
	inc hl			;5cb8
	cp 0ffh		;5cb9
	jr nz,muestra_busca		;5cbb
	djnz muestra_busca		;5cbd   ; la de este angulo
	ld (0e065h),hl		;5cbf   ; 0xE065: principio de la muestra de pasos de este angulo
	ld a,096h		;5cc2   ; 150 pasos
	ld d,a			;5cc4
	ld ix,0e600h		;5cc5   ; los de columnas
	ld iy,0e700h		;5cc9   ; los de filas
	ld a,(hl)			;5ccd   ; cada cuantos
	ld c,a			;5cce
	dec c			;5ccf   ; uno menos
	jp p,pasos_uno		;5cd0
	inc c			;5cd3   ; el 0 se queda en 0: siempre
pasos_uno:		; Un paso
	ld a,(0e05ch)		;5cd4   ; 0xE05C: angulo dentro del cuadrante, 1 a 19 (1 horizontal, 19 vertical)
	cp 00bh		;5cd7   ; mas alla de la diagonal, el eje largo son las filas
	jr nc,pasos_vertical		;5cd9
	ld a,(0e063h)		;5cdb   ; 0xE063: -1, 0 o 1: hacia donde va en columnas
	ld (ix+000h),a		;5cde   ; la columna, siempre
	ld a,c			;5ce1   ; la cuenta
	and a			;5ce2
	jr nz,pasos_no		;5ce3   ; aun no toca
	ld a,(0e064h)		;5ce5   ; 0xE064: -1, 0 o 1: hacia donde va en filas (en las lineas, el sentido)
	ld (iy+000h),a		;5ce8   ; ahora si, la fila
	inc hl			;5ceb
	ld a,(hl)			;5cec
	cp 0ffh		;5ced   ; el final de la muestra
	jr nz,pasos_cuenta		;5cef
	ld hl,(0e065h)		;5cf1   ; otra vez desde el principio
pasos_cuenta:		; La cuenta siguiente
	ld a,(hl)			;5cf4
	ld c,a			;5cf5
	dec c			;5cf6   ; uno menos: este paso ya cuenta
	jp p,pasos_sigue		;5cf7
	inc c			;5cfa
	jr pasos_sigue		;5cfb
pasos_no:		; Sin mover la fila
	xor a			;5cfd
	ld (iy+000h),a		;5cfe
	dec c			;5d01
pasos_sigue:		; Otro paso
	inc ix		;5d02
	inc iy		;5d04
	dec d			;5d06
	jr nz,pasos_uno		;5d07
	ret			;5d09
pasos_vertical:		; La fila, siempre
	ld a,(0e064h)		;5d0a   ; 0xE064: -1, 0 o 1: hacia donde va en filas (en las lineas, el sentido)
	ld (iy+000h),a		;5d0d
	ld a,c			;5d10
	and a			;5d11
	jr nz,pasos_vertical_no		;5d12   ; aun no toca
	ld a,(0e063h)		;5d14   ; 0xE063: -1, 0 o 1: hacia donde va en columnas
	ld (ix+000h),a		;5d17   ; ahora si, la columna
	inc hl			;5d1a
	ld a,(hl)			;5d1b
	cp 0ffh		;5d1c   ; el final de la muestra
	jr nz,pasos_vertical_cuenta		;5d1e
	ld hl,(0e065h)		;5d20   ; 0xE065: principio de la muestra de pasos de este angulo
pasos_vertical_cuenta:		; La cuenta siguiente
	ld a,(hl)			;5d23
	ld c,a			;5d24
	dec c			;5d25   ; uno menos: este paso ya cuenta
	jp p,pasos_sigue		;5d26
	inc c			;5d29
	jr pasos_sigue		;5d2a
pasos_vertical_no:		; Sin mover la columna
	xor a			;5d2c
	ld (ix+000h),a		;5d2d
	dec c			;5d30
	jr pasos_sigue		;5d31
multiplica:		; H por E, en HL
	ld l,000h		;5d33
	ld d,l			;5d35   ; D = 0
	ld b,008h		;5d36   ; ocho bits
multiplica_bit:		; Un bit
	add hl,hl			;5d38
	jr nc,multiplica_sigue		;5d39
	add hl,de			;5d3b
multiplica_sigue:		; Los ocho
	djnz multiplica_bit		;5d3c
	ret			;5d3e
raiz:		; La raiz cuadrada de HL, en A
	push hl			;5d3f
	push de			;5d40
	push bc			;5d41
	ld a,l			;5d42
	ld l,h			;5d43
	ld de,00040h		;5d44   ; el 0x40 entra por debajo: es el 01 de la raiz a mano
	ld h,d			;5d47
	ld b,008h		;5d48   ; ocho bits de raiz
raiz_bit:		; Prueba a restar
	and a			;5d4a
	sbc hl,de		;5d4b
	jr nc,raiz_uno		;5d4d   ; cabe
	add hl,de			;5d4f   ; no cabe: se deja como estaba
raiz_uno:		; El bit de la raiz
	ccf			;5d50
	rl d		;5d51
	add a,a			;5d53   ; los dos bits siguientes de HL
	adc hl,hl		;5d54
	add a,a			;5d56
	adc hl,hl		;5d57
	djnz raiz_bit		;5d59   ; los ocho
	ld a,d			;5d5b
	pop bc			;5d5c
	pop de			;5d5d
	pop hl			;5d5e
	ret			;5d5f
alturas:		; Las alturas del vuelo: sube recto un tercio y cae en arco otro tercio; luego dos botes, de un cuarto y un octavo, y rodar
	ld hl,(0e067h)		;5d60   ; 0xE067: los pasos del golpe
	ld h,000h		;5d63
	ld a,003h		;5d65   ; un tercio
	call divide		;5d67
	ld b,l			;5d6a
	ld c,000h		;5d6b   ; el vuelo; luego los botes
	push bc			;5d6d
	ld hl,0e800h		;5d6e   ; 0xE800: las alturas de cada paso (0xFF quieta, 0xFE hacia atras)
	ld (hl),000h		;5d71   ; en el suelo
alturas_arco:		; Un arco de 2 * B pasos
	ld a,b			;5d73
	cp 003h		;5d74   ; menos de tres: ya rueda
	jr c,alturas_rueda		;5d76
	xor a			;5d78
alturas_sube:		; Subiendo, una altura mas en cada paso
	inc hl			;5d79
	inc a			;5d7a
	ld (hl),a			;5d7b
	djnz alturas_sube		;5d7c
	pop bc			;5d7e
	push bc			;5d7f
	xor a			;5d80
	ld (0e068h),a		;5d81   ; 0xE068: paso dentro del arco
	ld a,b			;5d84
	ld (0e069h),a		;5d85   ; 0xE069: radio del arco
	ld a,(0e067h)		;5d88   ; 0xE067: los pasos del golpe
	sra a		;5d8b   ; la mitad del golpe: ahi actua el viento
	ld (0e08ch),a		;5d8d   ; 0xE08C: pasos que faltan para la mitad del vuelo, donde actuan el viento y el efecto
alturas_baja:		; Bajando, un cuarto de circunferencia
	ld a,(0e068h)		;5d90   ; 0xE068: paso dentro del arco
	inc a			;5d93
	ld (0e068h),a		;5d94   ; 0xE068: paso dentro del arco
	inc hl			;5d97
	call arco		;5d98   ; raiz de radio al cuadrado menos paso al cuadrado
	ld (hl),a			;5d9b
	djnz alturas_baja		;5d9c
	pop bc			;5d9e
	srl b		;5d9f   ; el bote, la mitad
	ld a,c			;5da1
	and a			;5da2
	jr nz,alturas_otro		;5da3   ; el segundo es la mitad del primero
	srl b		;5da5   ; el primero, la mitad de la mitad
	inc c			;5da7
alturas_otro:		; Otro arco
	push bc			;5da8
	jr alturas_arco		;5da9
alturas_rueda:		; Lo que falta, por el suelo
	ld a,(0e067h)		;5dab   ; 0xE067: los pasos del golpe
	sub l			;5dae
	ld b,a			;5daf
alturas_rueda_paso:		; A ras de suelo
	xor a			;5db0
	ld (hl),a			;5db1
	inc hl			;5db2
	djnz alturas_rueda_paso		;5db3
alturas_final:		; Y quieta hasta 0xE8FF
	ld (hl),0ffh		;5db5   ; quieta
	inc hl			;5db7
	ld a,h			;5db8
	cp 0e9h		;5db9   ; el final de las 256
	jr nz,alturas_final		;5dbb
	pop bc			;5dbd
	ret			;5dbe
arco:		; Raiz de (radio al cuadrado - paso al cuadrado)
	push hl			;5dbf
	push bc			;5dc0
	ld a,(0e068h)		;5dc1   ; 0xE068: paso dentro del arco
	ld h,a			;5dc4
	ld e,a			;5dc5
	call multiplica		;5dc6   ; el paso al cuadrado
	push hl			;5dc9
	ld a,(0e069h)		;5dca   ; 0xE069: radio del arco
	ld h,a			;5dcd
	ld e,a			;5dce
	call multiplica		;5dcf   ; el radio al cuadrado
	pop de			;5dd2
	and a			;5dd3
	sbc hl,de		;5dd4   ; la resta
	call raiz		;5dd6
	pop bc			;5dd9
	pop hl			;5dda
	ret			;5ddb

; ----------------------------------------------------------------------
; DATOS muestras_pasos: Cada cuantos pasos se avanza en el otro eje, para los
;   19 angulos; cada muestra acaba en 0xFF y se repite
;   0x5ddc..0x5e49  (109 bytes)
DATA_muestras_pasos:
	defb 0ffh,000h,0ffh,00bh,00ch,00bh,00ch,00bh,00ch,00bh,0ffh,006h,005h,006h,0ffh,004h	; 5ddc  ................
	defb 004h,004h,003h,0ffh,003h,003h,003h,002h,0ffh,003h,002h,002h,002h,002h,002h,002h	; 5dec  ................
	defb 0ffh,002h,002h,002h,001h,0ffh,001h,002h,001h,002h,001h,002h,001h,0ffh,001h,001h	; 5dfc  ................
	defb 001h,001h,002h,0ffh,001h,001h,001h,001h,001h,0ffh,001h,001h,001h,001h,002h,0ffh	; 5e0c  ................
	defb 001h,002h,001h,002h,001h,002h,001h,0ffh,002h,002h,002h,001h,0ffh,003h,002h,002h	; 5e1c  ................
	defb 002h,002h,002h,002h,0ffh,003h,003h,003h,002h,0ffh,004h,004h,004h,003h,0ffh,006h	; 5e2c  ................
	defb 005h,006h,0ffh,00bh,00ch,00bh,00ch,00bh,00ch,00bh,0ffh,000h,0ffh	; 5e3c  .............

; ======================================================================
; CODIGO 0x5e49..0x5ee5  (156 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== DONDE ESTA LA BOLA =====
; ----------------------------------------------------------------------
mira_suelo:		; Lo que hay debajo de la bola, por el color del punto: 1 bunker, 2 agua, 3 calle, 4 rough, 5 tronco, 6 copa, 7 salida o green, 8 negro
	push hl			;5e49
	push de			;5e4a
	push bc			;5e4b
	xor a			;5e4c
	ld (0e06ah),a		;5e4d   ; 0xE06A: donde esta la bola: 1 bunker, 2 agua, 3 calle, 4 rough, 5 tronco, 6 copa, 7 salida o green, 8 negro
	ld a,(0e056h)		;5e50   ; 0xE056: fila de la bola (y la columna en 0xE057)
	add a,009h		;5e53   ; el centro de la bola: nueve filas mas abajo
	ld (0e002h),a		;5e55   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	ld a,(0e057h)		;5e58   ; 0xE057: columna de la bola
	add a,007h		;5e5b   ; y siete columnas a la derecha
	ld (0e003h),a		;5e5d   ; 0xE003: columna del punto
	call sitio_vram		;5e60
	call 0004ah		;5e63   ; BIOS RDVRM - Reads the content of VRAM | el patron
	ld c,a			;5e66
	ld de,02000h		;5e67   ; los colores, 0x2000 por debajo
	and a			;5e6a
	sbc hl,de		;5e6b
	call 0004ah		;5e6d   ; BIOS RDVRM - Reads the content of VRAM | los dos colores
	push af			;5e70
	ld a,(0e006h)		;5e71   ; 0xE006: el bit dentro del byte: columna y 7
	and a			;5e74   ; el bit 7: ya esta
	jr z,suelo_color		;5e75
	ld b,a			;5e77
suelo_bit:		; El punto, al acarreo
	sla c		;5e78
	djnz suelo_bit		;5e7a
suelo_color:		; Encendido o apagado
	pop af			;5e7c
	sla c		;5e7d
	jr c,suelo_tinta		;5e7f   ; encendido: la tinta
	and 00fh		;5e81   ; el fondo
	jr suelo_busca		;5e83
suelo_tinta:		; La tinta, a los cuatro bits bajos
	and 0f0h		;5e85
	srl a		;5e87
	srl a		;5e89
	srl a		;5e8b
	srl a		;5e8d
suelo_busca:		; Los ocho colores que conoce
	ld b,008h		;5e8f
	ld c,a			;5e91
	ld hl,05ee5h		;5e92
suelo_prueba:		; Uno
	ld a,(hl)			;5e95
	cp c			;5e96
	jr z,suelo_es		;5e97   ; este es
	inc hl			;5e99
	djnz suelo_prueba		;5e9a
suelo_es:		; 8 menos su sitio en la tabla; 0 si no es ninguno
	ld a,b			;5e9c
	ld (0e06ah),a		;5e9d   ; 0xE06A: donde esta la bola: 1 bunker, 2 agua, 3 calle, 4 rough, 5 tronco, 6 copa, 7 salida o green, 8 negro
	pop bc			;5ea0
	pop de			;5ea1
	pop hl			;5ea2
	ret			;5ea3
rebota:		; La bola sale hacia cualquier lado; solo suena la primera vez
	push ix		;5ea4
	push iy		;5ea6
	push bc			;5ea8
	ld a,(0e08dh)		;5ea9   ; 0xE08D: 1 si la bola ya ha rebotado en un arbol
	and a			;5eac   ; ya ha rebotado
	jr nz,rebota_callada		;5ead
	call rebota_suena		;5eaf
	jr rebota_fin		;5eb2   ; a salir
rebota_callada:		; Sin sonido
	call rebota_azar		;5eb4
	jr rebota_fin		;5eb7
rebota_suena:		; Con sonido
	ld a,003h		;5eb9
	call suena		;5ebb   ; el tercer sonido
rebota_azar:		; Columnas y filas, cada una -1, 0 o 1
	call azar_16		;5ebe
	ld a,003h		;5ec1
	call divide		;5ec3   ; de 0 a 2
	dec a			;5ec6   ; de -1 a 1
	ld (0e063h),a		;5ec7   ; 0xE063: -1, 0 o 1: hacia donde va en columnas
	call azar_16		;5eca
	ld a,003h		;5ecd
	call divide		;5ecf   ; de 0 a 2
	dec a			;5ed2   ; de -1 a 1
	ld (0e064h),a		;5ed3   ; 0xE064: -1, 0 o 1: hacia donde va en filas (en las lineas, el sentido)
	call hace_pasos		;5ed6
	ret			;5ed9
rebota_fin:		; Se apunta
	ld a,001h		;5eda
	ld (0e08dh),a		;5edc   ; 0xE08D: 1 si la bola ya ha rebotado en un arbol
	pop bc			;5edf
	pop iy		;5ee0
	pop ix		;5ee2
	ret			;5ee4

; ----------------------------------------------------------------------
; DATOS colores_terreno: Los colores de la VRAM que se reconocen: negro (8),
;   verde medio (7), verde oscuro (6), rojo oscuro (5), amarillo claro (4),
;   verde claro (3), azul oscuro (2), gris (1)
;   0x5ee5..0x5eed  (8 bytes)
DATA_colores_terreno:
	defb 001h,002h,00ch,006h,00bh,003h,004h,00eh	; 5ee5  ........

; ----------------------------------------------------------------------
; DATOS texto_agua: "INTO WATERHAZARD "
;   0x5eed..0x5efe  (17 bytes)
DATA_texto_agua:
	defb 012h,017h,01dh,018h,024h,050h,03ah,04dh,03eh,04bh,041h,03ah,053h,03ah,04bh,03dh	; 5eed  ....$P:M>KA:S:K=
	defb 024h	; 5efd

; ----------------------------------------------------------------------
; DATOS texto_penalty: "PENALTY +1"
;   0x5efe..0x5f0f  (17 bytes)
DATA_texto_penalty:
	defb 019h,00eh,017h,00ah,015h,01dh,022h,024h,05bh,031h,024h,024h,024h,024h,024h,024h	; 5efe  ......"$[1$$$$$$
	defb 024h	; 5f0e

; ----------------------------------------------------------------------
; DATOS texto_ob: "OB. PENALTY +1"
;   0x5f0f..0x5f20  (17 bytes)
DATA_texto_ob:
	defb 048h,03bh,02eh,024h,019h,00eh,017h,00ah,015h,01dh,022h,024h,05bh,031h,024h,024h	; 5f0f  H;.$......"$[1$$
	defb 024h	; 5f1f

; ======================================================================
; CODIGO 0x5f20..0x6047  (295 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== EL VIENTO Y EL EFECTO =====
; ----------------------------------------------------------------------
viento:		; Gira la bola hacia donde sopla el viento, entre 1 y 7 direcciones, y luego el efecto; en el green lo usa para las cuestas
	ld a,(0e055h)		;5f20   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	dec a			;5f23
	ret z			;5f24   ; el putter vuela a ras de suelo: no le afecta
	cp 002h		;5f25
	ret z			;5f27   ; ni al PW
	push ix		;5f28
	push iy		;5f2a
	ld a,(0e08dh)		;5f2c   ; 0xE08D: 1 si la bola ya ha rebotado en un arbol
	and a			;5f2f
	jr z,viento_angulo		;5f30   ; no ha dado en un arbol
	pop iy		;5f32
	pop ix		;5f34
	ret			;5f36
viento_angulo:		; El angulo entre la bola y el viento
	xor a			;5f37
	ld (0e08eh),a		;5f38   ; 0xE08E: 0x4C si el viento la empuja hacia los numeros bajos
	ld hl,0e059h		;5f3b   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
	ld a,(0e08fh)		;5f3e   ; 0xE08F: direccion del viento, 1 a 76; en el green, la de la cuesta
	ld b,(hl)			;5f41
	sub b			;5f42   ; viento menos bola
	jr nc,viento_lado		;5f43
	add a,04ch		;5f45   ; mas 76
viento_lado:		; Por que lado esta mas cerca
	cp 026h		;5f47
	jr c,viento_fuerza		;5f49   ; por arriba
	ld b,a			;5f4b
	ld a,04ch		;5f4c   ; por el otro lado
	ld (0e08eh),a		;5f4e   ; 0xE08E: 0x4C si el viento la empuja hacia los numeros bajos
	sub b			;5f51   ; 76 menos el angulo
viento_fuerza:		; De lado empuja mas que de cara o a favor
	cp 013h		;5f52
	jr c,viento_multiplica		;5f54
	ld b,a			;5f56   ; pasado el cuarto de vuelta, vuelve a bajar
	ld a,026h		;5f57
	sub b			;5f59   ; 38 menos el angulo
viento_multiplica:		; Por la velocidad
	ld h,a			;5f5a
	ld a,(0e062h)		;5f5b   ; 0xE062: la velocidad del viento; en el green, los pasos que lleva frenando la bola
	ld e,a			;5f5e
	call multiplica		;5f5f
	ld a,012h		;5f62   ; entre 18
	call divide		;5f64
	ld b,l			;5f67
	ld a,b			;5f68
	and a			;5f69
	jr nz,viento_tope		;5f6a   ; algo
	ld b,001h		;5f6c   ; por lo menos 1: tambien con el viento a cero
viento_tope:		; Y como mucho 7
	cp 007h		;5f6e
	jr c,viento_gira		;5f70
	ld b,007h		;5f72
viento_gira:		; Hacia el lado del viento
	ld a,(0e08eh)		;5f74   ; 0xE08E: 0x4C si el viento la empuja hacia los numeros bajos
	and a			;5f77
	jr nz,viento_gira_atras		;5f78
	ld a,(0e059h)		;5f7a   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
	add a,b			;5f7d
	cp 04dh		;5f7e
	jr c,viento_guarda		;5f80   ; no se pasa
	sub 04bh		;5f82   ; menos 75: al pasar de 76 se salta una
	jr viento_guarda		;5f84
viento_gira_atras:		; Hacia los numeros bajos
	ld a,(0e059h)		;5f86   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
	sub b			;5f89
	jr nc,viento_cero		;5f8a
viento_da_la_vuelta:		; Mas 75
	add a,04bh		;5f8c
	jr viento_guarda		;5f8e
viento_cero:		; El 0 no existe
	jr z,viento_da_la_vuelta		;5f90
viento_guarda:		; La direccion nueva: los pasos otra vez, y el efecto
	ld (0e059h),a		;5f92   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
	call dibuja_flecha		;5f95
	call sentido		;5f98
	call hace_pasos		;5f9b   ; los pasos otra vez
	call efecto		;5f9e
	pop iy		;5fa1
	pop ix		;5fa3
	ret			;5fa5
efecto:		; El efecto elegido: a un lado o al otro, de 1 a 3 direcciones o de 4 a 6
	ld a,(0e090h)		;5fa6   ; 0xE090: el efecto: 1 y 2 a la izquierda, 3 recto, 4 y 5 a la derecha, 6 hacia atras
	sub 003h		;5fa9
	ret z			;5fab   ; recto
	jr c,efecto_izquierda		;5fac   ; a la izquierda
	ld b,a			;5fae
	ld a,0feh		;5faf
efecto_derecha:		; 1 con el efecto suave y 4 con el fuerte
	add a,003h		;5fb1
	djnz efecto_derecha		;5fb3
	push af			;5fb5
	call azar_16		;5fb6
	ld a,003h		;5fb9
	call divide		;5fbb   ; y de 0 a 2 mas
	pop bc			;5fbe
	add a,b			;5fbf
	ld b,a			;5fc0
	ld a,(0e059h)		;5fc1   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
	add a,b			;5fc4
	cp 04dh		;5fc5   ; se pasa de 76
	jr c,efecto_guarda		;5fc7
	sub 04ch		;5fc9   ; menos 76
efecto_guarda:		; La direccion nueva y sus pasos
	ld (0e059h),a		;5fcb   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
	call dibuja_flecha		;5fce
	call sentido		;5fd1
	call hace_pasos		;5fd4
	ret			;5fd7
efecto_izquierda:		; Lo mismo hacia el otro lado
	neg		;5fd8
	ld b,a			;5fda
	ld a,0feh		;5fdb
efecto_izquierda_suma:		; 1 o 4
	add a,003h		;5fdd
	djnz efecto_izquierda_suma		;5fdf
	push af			;5fe1
	call azar_16		;5fe2
	ld a,003h		;5fe5
	call divide		;5fe7   ; y de 0 a 2 mas
	pop bc			;5fea
	add a,b			;5feb
	ld b,a			;5fec
	ld a,(0e059h)		;5fed   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
	sub b			;5ff0
	jr nz,efecto_izquierda_mira		;5ff1
	inc a			;5ff3   ; el 0 no existe
	jr efecto_guarda		;5ff4
efecto_izquierda_mira:		; Se pasa por abajo
	jr nc,efecto_guarda		;5ff6
	add a,04ch		;5ff8   ; mas 76
	jr efecto_guarda		;5ffa
lee_par:		; Dos bytes de IX a HL
	ld l,(ix+000h)		;5ffc
	ld h,(ix+001h)		;5fff
	ret			;6002
mira_punto:		; El punto de 0xE002, en el acarreo
	ld hl,(0e004h)		;6003   ; 0xE004: donde cae ese punto en los patrones de la VRAM
	call 0004ah		;6006   ; BIOS RDVRM - Reads the content of VRAM
	ld c,a			;6009
	ld a,(0e006h)		;600a   ; 0xE006: el bit dentro del byte: columna y 7
	inc a			;600d   ; y uno mas: el bit sale por arriba
	ld b,a			;600e
mira_punto_bit:		; Hasta el
	sla c		;600f
	djnz mira_punto_bit		;6011
	ret			;6013
mira_alrededor:		; Los ocho puntos que rodean a la bola: 0xAA o 0x55 son los cuadritos de fuera
	ld hl,(0e002h)		;6014   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	push hl			;6017
	ld de,06047h		;6018   ; las ocho parejas
	ld h,000h		;601b
	ld b,008h		;601d
alrededor_punto:		; Uno
	push bc			;601f
	push hl			;6020
	ld hl,(0e002h)		;6021   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	ld a,(de)			;6024   ; la columna
	add a,h			;6025
	ld (0e003h),a		;6026   ; 0xE003: columna del punto
	inc de			;6029
	ld a,(de)			;602a   ; la fila
	add a,l			;602b
	ld (0e002h),a		;602c   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	inc de			;602f
	push de			;6030
	call sitio_vram		;6031
	call mira_punto		;6034   ; encendido o apagado
	pop de			;6037
	pop hl			;6038
	rl h		;6039   ; a un bit
	pop bc			;603b
	djnz alrededor_punto		;603c
	ld a,h			;603e
	ld (0e02dh),a		;603f   ; 0xE02D: los ocho puntos que rodean a la bola, un bit cada uno
	pop hl			;6042
	ld (0e002h),hl		;6043   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	ret			;6046

; ----------------------------------------------------------------------
; DATOS ocho_vecinos: El paseo por los ocho puntos de alrededor, cada uno
;   desde el anterior (columna, fila), del bit 7 al 0
;   0x6047..0x6057  (16 bytes)
DATA_ocho_vecinos:
	defb 0ffh,000h	; 6047
	defb 000h,0ffh	; 6049
	defb 001h,000h	; 604b
	defb 001h,000h	; 604d
	defb 000h,001h	; 604f
	defb 000h,001h	; 6051
	defb 0ffh,000h	; 6053
	defb 0ffh,000h	; 6055

; ======================================================================
; CODIGO 0x6057..0x611d  (198 bytes)
; ======================================================================


rellena:		; Vacia una zona de puntos encendidos desde 0xE002, fila a fila; guarda en la pila los tramos de arriba y de abajo que quedan por mirar
	xor a			;6057
	ld (0e033h),a		;6058   ; 0xE033: semillas del relleno que quedan en la pila
rellena_tramo:		; Un tramo
	call hay_punto		;605b
	jp nc,rellena_otra		;605e   ; ya esta vacio
rellena_izquierda:		; Hasta el borde izquierdo del tramo
	ld a,(0e003h)		;6061   ; 0xE003: columna del punto
	and a			;6064
	jr z,rellena_empieza		;6065   ; el de la pantalla
	dec a			;6067
	ld (0e003h),a		;6068   ; 0xE003: columna del punto
	call hay_punto		;606b
	jr c,rellena_izquierda		;606e   ; sigue
	ld hl,0e003h		;6070   ; 0xE003: columna del punto
	inc (hl)			;6073
rellena_empieza:		; Sin semillas de este tramo
	xor a			;6074
	ld (0e034h),a		;6075   ; 0xE034: 1 si arriba ya se apunto la semilla de este tramo
	ld (0e035h),a		;6078   ; 0xE035: 1 si abajo ya se apunto la semilla de este tramo
	call sitio_vram		;607b
rellena_punto:		; Un punto, y mira el de arriba y el de abajo
	call apaga_punto		;607e
	ld a,(0e002h)		;6081   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	cp 030h		;6084   ; la primera fila del campo
	jp z,rellena_abajo		;6086
	ld a,(0e034h)		;6089   ; 0xE034: 1 si arriba ya se apunto la semilla de este tramo
	and a			;608c
	jr z,rellena_arriba		;608d
	ld hl,0e002h		;608f   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	dec (hl)			;6092
	call hay_punto		;6093
	jr c,rellena_arriba_vuelve		;6096   ; sigue el mismo tramo de arriba
	xor a			;6098
	ld (0e034h),a		;6099   ; 0xE034: 1 si arriba ya se apunto la semilla de este tramo
rellena_arriba_vuelve:		; A su fila
	ld hl,0e002h		;609c   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	inc (hl)			;609f
	jr rellena_abajo		;60a0
rellena_arriba:		; La fila de arriba
	ld hl,0e002h		;60a2   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	dec (hl)			;60a5
	call hay_punto		;60a6
	jr nc,rellena_arriba_fin		;60a9   ; vacio
	ld hl,(0e002h)		;60ab   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	push hl			;60ae   ; su sitio, a la pila
	ld hl,0e033h		;60af   ; 0xE033: semillas del relleno que quedan en la pila
	inc (hl)			;60b2
	ld a,001h		;60b3
	ld (0e034h),a		;60b5   ; 0xE034: 1 si arriba ya se apunto la semilla de este tramo
rellena_arriba_fin:		; A su fila
	ld hl,0e002h		;60b8   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	inc (hl)			;60bb
rellena_abajo:		; La fila de abajo
	ld a,(0e002h)		;60bc   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	cp 0bfh		;60bf   ; la ultima fila
	jp z,rellena_derecha		;60c1
	ld a,(0e035h)		;60c4   ; 0xE035: 1 si abajo ya se apunto la semilla de este tramo
	and a			;60c7
	jr z,rellena_abajo_mira		;60c8
	ld a,(0e002h)		;60ca   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	inc a			;60cd
	ld (0e002h),a		;60ce   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	call hay_punto		;60d1
	jr c,rellena_abajo_vuelve		;60d4   ; sigue el mismo tramo de abajo
	xor a			;60d6
	ld (0e035h),a		;60d7   ; 0xE035: 1 si abajo ya se apunto la semilla de este tramo
rellena_abajo_vuelve:		; A su fila
	ld hl,0e002h		;60da   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	dec (hl)			;60dd
	jr rellena_derecha		;60de
rellena_abajo_mira:		; Uno nuevo
	ld hl,0e002h		;60e0   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	inc (hl)			;60e3
	call hay_punto		;60e4
	jr nc,rellena_abajo_fin		;60e7   ; vacio
	ld hl,(0e002h)		;60e9   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	push hl			;60ec   ; su sitio, a la pila
	ld hl,0e033h		;60ed   ; 0xE033: semillas del relleno que quedan en la pila
	inc (hl)			;60f0
	ld a,001h		;60f1
	ld (0e035h),a		;60f3   ; 0xE035: 1 si abajo ya se apunto la semilla de este tramo
rellena_abajo_fin:		; A su fila
	ld hl,0e002h		;60f6   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	dec (hl)			;60f9
rellena_derecha:		; El punto de la derecha
	ld hl,0e003h		;60fa   ; 0xE003: columna del punto
	inc (hl)			;60fd
	jr z,rellena_otra		;60fe   ; el borde de la pantalla
	call hay_punto		;6100
	jp c,rellena_punto		;6103   ; encendido
rellena_otra:		; Otra semilla de la pila
	ld a,(0e033h)		;6106   ; 0xE033: semillas del relleno que quedan en la pila
	sub 001h		;6109   ; una menos
	ret c			;610b   ; ninguna: ha acabado
	ld (0e033h),a		;610c   ; 0xE033: semillas del relleno que quedan en la pila
	pop hl			;610f
	ld (0e002h),hl		;6110   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	jp rellena_tramo		;6113
hay_punto:		; El punto de 0xE002, en el acarreo
	call sitio_vram		;6116
	call mira_punto		;6119
	ret			;611c

; ----------------------------------------------------------------------
; DATOS texto_espera: "WAIT A MOMENT"
;   0x611d..0x612e  (17 bytes)
DATA_texto_espera:
	defb 020h,00ah,012h,01dh,024h,00ah,024h,016h,018h,016h,00eh,017h,01dh,024h,024h,024h	; 611d   ...$.$......$$$
	defb 024h	; 612d

; ======================================================================
; CODIGO 0x612e..0x61f3  (197 bytes)
; ======================================================================


compara_golpes:		; Los golpes de los dos jugadores en el hoyo que acaba
	ld a,(ix-001h)		;612e
	ld b,(ix+011h)		;6131   ; los del jugador 2, 18 bytes mas alla
	cp b			;6134
	ret			;6135
tapa_campo:		; Las 18 filas del campo con el caracter 0xFF: se dibuja sin que se vea
	ld hl,03cc0h		;6136
	ld bc,00240h		;6139
	ld a,0ffh		;613c
	call 00056h		;613e   ; BIOS FILVRM - Fills VRAM with value
	ret			;6141
casillas_campo:		; Cada casilla del campo con su caracter: aparece lo dibujado
	ld hl,03cc0h		;6142
	ld b,003h		;6145   ; los tres tercios; el primero empieza en 0xC0
	ld a,0c0h		;6147
casillas_una:		; Una
	call 0004dh		;6149   ; BIOS WRTVRM - Writes data in VRAM
	inc hl			;614c
	inc a			;614d
	jr nz,casillas_una		;614e
	djnz casillas_una		;6150
	ret			;6152
borra_rotulo:		; Dos espacios en el 1P o el 2P
	ld hl,0e09fh		;6153   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	bit 6,(hl)		;6156
	ret z			;6158   ; un jugador: no hay rotulo
	ld hl,03c12h		;6159
	call mitad_del_que_tira		;615c   ; en la mitad del que tira
	ld a,024h		;615f
	call 0004dh		;6161   ; BIOS WRTVRM - Writes data in VRAM
	inc hl			;6164
	call 0004dh		;6165   ; BIOS WRTVRM - Writes data in VRAM
	ret			;6168
parpadeo_lento:		; El parpadeo mientras se apunta
	ld de,00300h		;6169
parpadeo_periodo:		; Con el periodo DE
	ld (0e0b0h),de		;616c   ; 0xE0B0: periodo del parpadeo
	ld (0e0aeh),de		;6170   ; 0xE0AE: cuenta del parpadeo
	ret			;6174

; ----------------------------------------------------------------------
; ===== APUNTAR Y FUERZA =====
; ----------------------------------------------------------------------
apunta:		; Direccion y fuerza; con el boton 2 se vuelve al paso anterior
	ld a,001h		;6175
	ld (0e0adh),a		;6177   ; 0xE0AD: parpadeo del rotulo del jugador: bit 0 encendido, bit 1 borrado
L_617A:
	call parpadeo_lento		;617a   ; parpadea despacio
apunta_direccion:		; La direccion
	call pide_direccion		;617d
	call suelta		;6180
	call suena_boton		;6183
	ld a,(0e091h)		;6186   ; 0xE091: aviso entre rutinas: con boton 2 se vuelve atras; en el agua, ya ha botado; en el green, puede saltar
	and a			;6189
	jr z,apunta_fuerza		;618a   ; con el boton 1
	ld a,(0e055h)		;618c   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	cp 00fh		;618f   ; en el green no hay palo que elegir
	jr z,apunta_fuerza		;6191
	pop af			;6193   ; tira la vuelta
	jp elige_palo		;6194   ; y a elegir palo
apunta_fuerza:		; La fuerza, con el parpadeo rapido
	xor a			;6197
	ld (0e091h),a		;6198   ; 0xE091: aviso entre rutinas: con boton 2 se vuelve atras; en el agua, ya ha botado; en el green, puede saltar
	ld de,00020h		;619b
	call parpadeo_periodo		;619e
	call pide_fuerza		;61a1
	ld a,(0e091h)		;61a4   ; 0xE091: aviso entre rutinas: con boton 2 se vuelve atras; en el agua, ya ha botado; en el green, puede saltar
	and a			;61a7
	jr z,apunta_fin		;61a8   ; con el boton 1
	call suena_boton		;61aa
	xor a			;61ad
	ld (0e091h),a		;61ae   ; 0xE091: aviso entre rutinas: con boton 2 se vuelve atras; en el agua, ya ha botado; en el green, puede saltar
	jr L_617A		;61b1   ; otra vez la direccion
apunta_fin:		; El rotulo, puesto
	call pinta_rotulos		;61b3
	xor a			;61b6
	ld (0e0adh),a		;61b7   ; 0xE0AD: parpadeo del rotulo del jugador: bit 0 encendido, bit 1 borrado
	ret			;61ba
pasos_del_angulo:		; De puntos a pasos: en diagonal hacen falta menos
	ld a,(0e05ch)		;61bb   ; 0xE05C: angulo dentro del cuadrante, 1 a 19 (1 horizontal, 19 vertical)
	ld b,a			;61be
	ld ix,05c31h		;61bf   ; la tabla empieza en 0x5C32
pasos_angulo_busca:		; El de este angulo
	inc ix		;61c3
	djnz pasos_angulo_busca		;61c5
	ld e,(ix+000h)		;61c7
	call multiplica		;61ca
	ld a,0ffh		;61cd   ; entre 255
	call divide		;61cf
	ld a,l			;61d2
	inc a			;61d3   ; y uno mas
	ld (0e067h),a		;61d4   ; 0xE067: los pasos del golpe
	ret			;61d7
pinta_rotulos:		; 1P, y 2P si hay dos jugadores
	ld ix,061f3h		;61d8
	ld hl,03c12h		;61dc
	call pinta_texto		;61df
	ld hl,0e09fh		;61e2   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	bit 6,(hl)		;61e5
	ret z			;61e7   ; no hay segundo
	ld hl,03c17h		;61e8
	ld ix,061f6h		;61eb
	call pinta_texto		;61ef
	ret			;61f2

; ----------------------------------------------------------------------
; DATOS texto_1p_2p: "1P" y "2P", el rotulo del que tira
;   0x61f3..0x61f9  (6 bytes)
DATA_texto_1p_2p:
	defb 001h,019h,07ah	; 61f3
	defb 002h,019h,07ah	; 61f6

; ======================================================================
; CODIGO 0x61f9..0x64c8  (719 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== LA PARTIDA =====
; ----------------------------------------------------------------------
partida:		; Una partida desde cero: hoyo 1, sin golpes y la tarjeta vacia
	ld de,07717h		;61f9   ; el primer hoyo
	ld (0e07fh),de		;61fc   ; 0xE07F: puntero a los datos de los hoyos en la ROM
	xor a			;6200
	ld (0e074h),a		;6201   ; 0xE074: resultado del jugador que tira: golpes sobre el par, o hoyos ganados
	ld (0e09dh),a		;6204   ; 0xE09D: resultado del otro jugador
	ld (0e0a6h),a		;6207   ; 0xE0A6: 1 en el desempate
	ld (0e09fh),a		;620a   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	inc a			;620d
	ld (0e082h),a		;620e   ; 0xE082: el hoyo que toca, 19 al acabar
	ld (0e081h),a		;6211   ; 0xE081: numero del hoyo, 1 a 18
	ld (0e083h),a		;6214   ; 0xE083: un 1 que no lee nadie
	ld hl,0e901h		;6217   ; 0xE901: la tarjeta: 18 hoyos del jugador 1 y, en 0xE913, los del 2
	ld (0e097h),hl		;621a   ; 0xE097: puntero a la tarjeta: los golpes de cada hoyo (0xE901)
	ld hl,0e901h		;621d   ; 0xE901: la tarjeta: 18 hoyos del jugador 1 y, en 0xE913, los del 2
	ld de,0e902h		;6220   ; los 36 hoyos de la tarjeta y uno mas
	ld a,0ffh		;6223   ; 0xFF: sin jugar
	ld bc,00024h		;6225
	ld (hl),a			;6228
	ldir		;6229
L_622B:
	ld hl,03c52h		;622b   ; los resultados del panel, en blanco
	ld bc,00007h		;622e
	ld a,024h		;6231   ; espacios
	call 00056h		;6233   ; BIOS FILVRM - Fills VRAM with value
	ld hl,03c72h		;6236
	ld bc,00007h		;6239
	call 00056h		;623c   ; BIOS FILVRM - Fills VRAM with value
hoyo:		; Un hoyo: numeros del panel, dibujo desde arriba, y golpes hasta el green
	ld a,(0e09fh)		;623f   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	and 003h		;6242   ; se queda quien tiene el honor y quien tiraba
	ld hl,0e0a1h		;6244   ; 0xE0A1: lo elegido en el menu; luego, los bits fijos del estado
	or (hl)			;6247   ; lo fijo del modo
	ld (0e09fh),a		;6248   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	call llena_campo		;624b
	ld a,0b3h		;624e   ; y de color
	call pinta_campo		;6250
	xor a			;6253
	ld (0ee13h),a		;6254   ; 0xEE13: color de la bandera
	ld (0ee0fh),a		;6257   ; 0xEE0F: color de la sombra
	ld (0e06ah),a		;625a   ; 0xE06A: donde esta la bola: 1 bunker, 2 agua, 3 calle, 4 rough, 5 tronco, 6 copa, 7 salida o green, 8 negro
	ld hl,(0e07fh)		;625d   ; 0xE07F: puntero a los datos de los hoyos en la ROM
	ld a,(hl)			;6260
	ld (0e07eh),a		;6261   ; 0xE07E: el par del hoyo
	add a,007h		;6264
	ld (0e0a2h),a		;6266   ; los golpes que se permiten: el par mas 7
	ld de,0f002h		;6269   ; los datos del hoyo a la RAM
hoyo_copia:		; Hasta el 0xFE
	ld a,(hl)			;626c
	ld (de),a			;626d
	inc hl			;626e
	inc de			;626f
	cp 0feh		;6270
	jr nz,hoyo_copia		;6272
	ld (0e07fh),hl		;6274   ; 0xE07F: puntero a los datos de los hoyos en la ROM
	ld hl,0f006h		;6277   ; detras del par y los metros
	ld (0e053h),hl		;627a   ; 0xE053: puntero a los datos del hoyo en RAM (0xF006)
	call pinta_numeros		;627d   ; el hoyo, el par y los metros
	ld a,0bfh		;6280   ; las bolas, quitadas
	ld (0e056h),a		;6282   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ld (0e09bh),a		;6285   ; 0xE09B: la bola del otro jugador (fila, columna)
	call pinta_bola		;6288
	call viento_nuevo		;628b   ; el viento
	ld hl,0611dh		;628e   ; WAIT A MOMENT
	call pinta_mensaje		;6291
	call pinta_rotulos		;6294
	call pinta_hoyo		;6297   ; lo dibuja
	ld a,001h		;629a
	ld (0e05ah),a		;629c   ; 0xE05A: direccion a la que apunta el jugador, 1 a 76
	ld (0e059h),a		;629f   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
	xor a			;62a2   ; la bola en el suelo
	ld (0e058h),a		;62a3   ; 0xE058: dibujo de la bola: el tamano segun la altura
	ld a,(0e06bh)		;62a6   ; 0xE06B: el hoyo: fila (y la columna en 0xE06C)
	dec a			;62a9   ; la fila del hoyo dentro del dibujo
	ld (0e06bh),a		;62aa   ; 0xE06B: el hoyo: fila (y la columna en 0xE06C)
	add a,006h		;62ad   ; el centro, seis filas mas abajo
	ld (0e07ch),a		;62af   ; 0xE07C: centro del green: fila
	ld a,(0e06ch)		;62b2   ; 0xE06C: columna del hoyo
	add a,004h		;62b5   ; cuatro columnas mas
	ld (0e06ch),a		;62b7   ; 0xE06C: columna del hoyo
	add a,007h		;62ba   ; y el centro, siete mas
	ld (0e07dh),a		;62bc   ; 0xE07D: centro del green: columna
	ld hl,(0e06bh)		;62bf   ; 0xE06B: el hoyo: fila (y la columna en 0xE06C)
	push hl			;62c2
	call azar_16		;62c3   ; el agujero, al azar cerca del centro
	ld a,007h		;62c6   ; siete columnas
	call divide		;62c8
	pop hl			;62cb
	sub 002h		;62cc   ; de -2 a 4
	add a,h			;62ce
	ld h,a			;62cf
	push hl			;62d0
	call azar_16		;62d1
	ld a,00ah		;62d4   ; diez filas
	call divide		;62d6
	pop hl			;62d9
	sub 005h		;62da   ; de -5 a 4
	add a,l			;62dc
	ld l,a			;62dd
	ld (0e06bh),hl		;62de   ; 0xE06B: el hoyo: fila (y la columna en 0xE06C)
	ld de,00708h		;62e1   ; el centro del sprite
	add hl,de			;62e4
	ld (0e002h),hl		;62e5   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	call sitio_vram		;62e8
	ld hl,(0e004h)		;62eb   ; el punto del agujero
	ld de,02000h		;62ee
	and a			;62f1
	sbc hl,de		;62f2
	call 0004ah		;62f4   ; BIOS RDVRM - Reads the content of VRAM
	and 0f0h		;62f7   ; el mismo color de tinta, y negro debajo
	call 0004dh		;62f9   ; BIOS WRTVRM - Writes data in VRAM
	call apaga_punto		;62fc   ; el agujero, un punto
	ld hl,(0e056h)		;62ff   ; 0xE056: fila de la bola (y la columna en 0xE057)
	dec hl			;6302   ; la bola, una fila mas arriba
	ld (0e056h),hl		;6303   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ld a,(0e09fh)		;6306   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	bit 6,a		;6309
	jr z,L_6310		;630b   ; hay otro jugador
	ld (0e09bh),hl		;630d   ; la suya en el mismo sitio
L_6310:
	ld hl,(0e06bh)		;6310   ; 0xE06B: el hoyo: fila (y la columna en 0xE06C)
	ld (0ee10h),hl		;6313   ; 0xEE10: sprite 4: la bandera
	ld a,04ch		;6316   ; la bandera
	ld (0ee12h),a		;6318   ; 0xEE12: dibujo de la bandera
	ld a,00ah		;631b   ; amarilla
	ld (0ee13h),a		;631d   ; 0xEE13: color de la bandera
	call pinta_bola		;6320
	xor a			;6323
	ld (0e071h),a		;6324   ; 0xE071: golpes de este hoyo del jugador que tira
	ld (0e09eh),a		;6327   ; 0xE09E: golpes del otro jugador
	ld (0e06ah),a		;632a   ; 0xE06A: donde esta la bola: 1 bunker, 2 agua, 3 calle, 4 rough, 5 tronco, 6 copa, 7 salida o green, 8 negro
	ld (0e0a0h),a		;632d   ; 0xE0A0: donde esta la bola del otro
	ld a,00dh		;6330   ; el W1
	ld (0e055h),a		;6332   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	ld (0e0b4h),a		;6335   ; 0xE0B4: el ultimo palo del jugador 1
	ld (0e0b9h),a		;6338   ; 0xE0B9: el ultimo palo del jugador 2
golpe_siguiente:		; Quien tira, y un golpe mas
	call quien_tira		;633b
	ld hl,0e071h		;633e   ; 0xE071: golpes de este hoyo del jugador que tira
	inc (hl)			;6341   ; el golpe que va a dar
	call pinta_golpes		;6342
	ld a,(0e0a2h)		;6345   ; 0xE0A2: los golpes que se permiten: el par mas 7
	ld hl,0e071h		;6348   ; 0xE071: golpes de este hoyo del jugador que tira
	cp (hl)			;634b
	jp c,dentro_desde_fuera		;634c   ; se ha pasado de los permitidos
	call ya_perdido		;634f
	jp c,hoyo_perdido		;6352   ; en match play, ya no puede ganar el hoyo
	call pinta_bola		;6355
	call propone		;6358   ; hacia donde y con que palo
	ld de,00300h		;635b   ; el parpadeo, despacio
	ld (0e0aeh),de		;635e   ; 0xE0AE: cuenta del parpadeo
	ld (0e0b0h),de		;6362   ; 0xE0B0: periodo del parpadeo
	ld a,001h		;6366
	ld (0e0adh),a		;6368   ; 0xE0AD: parpadeo del rotulo del jugador: bit 0 encendido, bit 1 borrado
elige_palo:		; El palo
	call quita_flecha		;636b
	call pide_palo		;636e
	ld hl,0e0b4h		;6371   ; se guarda por si se arranco con SELECT
	call mitad_del_que_tira		;6374
	ld a,(0e055h)		;6377   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	ld (hl),a			;637a
	call suena_boton		;637b
	xor a			;637e   ; el boton 2, sin usar
	ld (0e091h),a		;637f   ; 0xE091: aviso entre rutinas: con boton 2 se vuelve atras; en el agua, ya ha botado; en el green, puede saltar
	call apunta		;6382
	ld a,(0e055h)		;6385   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	cp 001h		;6388
	jr nz,suena_golpe		;638a
	ld a,003h		;638c   ; con el putter suena otra cosa
	jr da_golpe		;638e
suena_golpe:		; El golpe
	ld a,001h		;6390
da_golpe:		; Suena y sale
	call suena		;6392
	ld a,(0e06ah)		;6395   ; 0xE06A: donde esta la bola: 1 bunker, 2 agua, 3 calle, 4 rough, 5 tronco, 6 copa, 7 salida o green, 8 negro
	ld (0e0b2h),a		;6398   ; 0xE0B2: donde estaba la bola antes del golpe
	call golpe		;639b   ; todo el vuelo
	ld a,0bfh		;639e   ; sin sombra
	ld (0ee0ch),a		;63a0   ; 0xEE0C: sprite 3: la sombra
	call pinta_bola		;63a3
	ld a,(0e06ah)		;63a6   ; 0xE06A: donde esta la bola: 1 bunker, 2 agua, 3 calle, 4 rough, 5 tronco, 6 copa, 7 salida o green, 8 negro
	cp 001h		;63a9
	call z,bunker_lejos_del_borde		;63ab   ; en un bunker, se separa del borde
	ld a,(0e057h)		;63ae   ; 0xE057: columna de la bola
	add a,007h		;63b1   ; el centro de la bola contra el centro del green
	ld hl,0e07dh		;63b3   ; 0xE07D: centro del green: columna
	sub (hl)			;63b6
	jr nc,mira_green		;63b7   ; a la derecha
	neg		;63b9
mira_green:		; Menos de 12 columnas
	cp 00ch		;63bb
	jr nc,no_esta_en_el_green		;63bd
	ld a,(0e056h)		;63bf   ; 0xE056: fila de la bola (y la columna en 0xE057)
	add a,007h		;63c2
	ld hl,0e07ch		;63c4   ; 0xE07C: centro del green: fila
	sub (hl)			;63c7   ; y las filas
	jr nc,mira_green_filas		;63c8
	neg		;63ca
mira_green_filas:		; Menos de 8 filas: esta en el green
	cp 008h		;63cc
	jr c,en_el_green		;63ce
no_esta_en_el_green:		; El mensaje de donde ha caido, y otro golpe
	call mensaje_terreno		;63d0
	jp golpe_siguiente		;63d3
en_el_green:		; Se apunta en su bit
	ld hl,0e09fh		;63d6   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	bit 1,(hl)		;63d9
	jr nz,en_el_green_2		;63db   ; el jugador 2
	set 2,(hl)		;63dd
	jr mira_agujero		;63df
en_el_green_2:		; El suyo
	set 3,(hl)		;63e1
mira_agujero:		; Si se ha parado justo en el agujero, ha entrado
	ld hl,0e06ch		;63e3   ; 0xE06C: columna del hoyo
	ld a,(0e057h)		;63e6   ; 0xE057: columna de la bola
	cp (hl)			;63e9
	jr nz,mira_los_dos		;63ea
	dec hl			;63ec
	ld a,(0e056h)		;63ed   ; y la fila
	cp (hl)			;63f0
	jp z,dentro_desde_fuera		;63f1   ; dentro
mira_los_dos:		; Hasta que esten los dos
	ld hl,0e09fh		;63f4   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	ld a,(hl)			;63f7
	and 030h		;63f8   ; han acabado los dos
	cp 030h		;63fa
	jp z,salta_cuestas		;63fc   ; sin pasar por el green
	ld a,(hl)			;63ff
	and 00ch		;6400   ; los dos en el green
	cp 00ch		;6402
	jp nz,golpe_siguiente		;6404   ; falta uno
	ld b,0c8h		;6407   ; un momento
	call espera		;6409
	call apaga_pantalla		;640c
	call quita_viento		;640f
	call borra_hueco		;6412   ; la velocidad del viento, fuera del panel
	ld hl,0611dh		;6415   ; WAIT A MOMENT
	call pinta_mensaje		;6418
	call green		;641b   ; y a patear
hoyo_acabado:		; El hoyo siguiente
	ld hl,0e081h		;641e   ; 0xE081: numero del hoyo, 1 a 18
	inc (hl)			;6421
	call honor		;6422   ; el honor, y en match play de quien ha sido
	ld hl,0e082h		;6425   ; 0xE082: el hoyo que toca, 19 al acabar
	inc (hl)			;6428
	ld a,(hl)			;6429
	cp 00ah		;642a   ; tras el hoyo 9
	jr z,mira_tarjeta		;642c
	cp 013h		;642e   ; y tras el 18
	jr nz,mira_final		;6430
mira_tarjeta:		; La tarjeta, menos en match play
	ld hl,0e09fh		;6432   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	bit 7,(hl)		;6435
	jr nz,mira_final		;6437
	call tarjeta		;6439
mira_final:		; Si ya se sabe quien gana
	call mira_ventaja		;643c
	call mira_desempate		;643f
	call apaga_pantalla		;6442
	ld a,(0e082h)		;6445   ; 0xE082: el hoyo que toca, 19 al acabar
	cp 013h		;6448
	jp nz,L_622B		;644a   ; quedan hoyos
fin_partida:		; A la portada, con la pantalla apagada
	call espera_interrupcion		;644d   ; espera la interrupcion
	call apaga_pantalla		;6450
	jp portada		;6453
mira_desempate:		; Al acabar los 18 empatados se juegan otra vez los hoyos 16, 17 y 18
	ld hl,0e09fh		;6456   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	bit 6,(hl)		;6459
	ret z			;645b   ; un jugador
	ld a,(0e082h)		;645c   ; 0xE082: el hoyo que toca, 19 al acabar
	cp 011h		;645f   ; antes del 17 no hay nada que mirar
	ret c			;6461
	ld a,(0e0a6h)		;6462   ; 0xE0A6: 1 en el desempate
	and a			;6465
	jr nz,desempate_mira		;6466   ; ya esta en el desempate
	ld a,(0e082h)		;6468   ; 0xE082: el hoyo que toca, 19 al acabar
	cp 013h		;646b
	ret nz			;646d   ; no se han acabado
	ld a,(0e074h)		;646e   ; 0xE074: resultado del jugador que tira: golpes sobre el par, o hoyos ganados
	ld hl,0e09dh		;6471   ; 0xE09D: resultado del otro jugador
	cp (hl)			;6474
	jr nz,ganador		;6475   ; no van empatados: hay ganador
	call vuelve_al_16		;6477
	ld hl,0e09fh		;647a   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	bit 7,(hl)		;647d
	ret z			;647f   ; a golpes, la tarjeta ya lo ha dicho
	ld hl,064d9h		;6480   ; ENTER PLAY OFF
	call pinta_mensaje		;6483
	ld b,000h		;6486   ; 256 esperas
	call espera		;6488
	ret			;648b
desempate_mira:		; En el desempate, gana el primero que se adelante
	ld a,(0e074h)		;648c   ; 0xE074: resultado del jugador que tira: golpes sobre el par, o hoyos ganados
	ld hl,0e09dh		;648f   ; 0xE09D: resultado del otro jugador
	cp (hl)			;6492
	jp nz,ganador		;6493   ; hay ganador
	ld a,(0e082h)		;6496   ; 0xE082: el hoyo que toca, 19 al acabar
	cp 013h		;6499
	ret nz			;649b   ; quedan hoyos
	call vuelve_al_16		;649c   ; otra vez al 16
	ret			;649f
ganador:		; WINNER IS PLAYER 1, o 2
	ld hl,064c8h		;64a0
	call pinta_mensaje		;64a3
	ld hl,0e09fh		;64a6   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	bit 7,(hl)		;64a9
	jp z,fin_partida		;64ab   ; a golpes se va a la portada sin esperar: el mensaje no llega a leerse
	ld hl,03c33h		;64ae   ; en match play, la cifra de la ventaja
	call 0004ah		;64b1   ; BIOS RDVRM - Reads the content of VRAM
	cp 024h		;64b4   ; no esta en el lado del 1
	jr nz,L_64C0		;64b6
	ld a,002h		;64b8
	ld hl,03cbah		;64ba   ; y el 1 se cambia por un 2
	call 0004dh		;64bd   ; BIOS WRTVRM - Writes data in VRAM
L_64C0:
	ld b,000h		;64c0   ; 256 esperas
	call espera		;64c2
	jp fin_y_espera		;64c5   ; GAME OVER

; ----------------------------------------------------------------------
; DATOS texto_ganador: "WINNER IS PLAYER 1"
;   0x64c8..0x64d9  (17 bytes)
DATA_texto_ganador:
	defb 020h,012h,017h,017h,00eh,01bh,024h,012h,01ch,024h,019h,015h,00ah,022h,00eh,01bh	; 64c8   .....$..$..."..
	defb 001h	; 64d8

; ----------------------------------------------------------------------
; DATOS texto_desempate: "ENTER PLAY OFF"
;   0x64d9..0x64ea  (17 bytes)
DATA_texto_desempate:
	defb 03eh,047h,04dh,03eh,04bh,024h,049h,045h,03ah,052h,024h,048h,03fh,03fh,024h,024h	; 64d9  >GM>K$IE:R$H??$$
	defb 024h	; 64e9

; ======================================================================
; CODIGO 0x64ea..0x659b  (177 bytes)
; ======================================================================


vuelve_al_16:		; Prepara el desempate: el hoyo 16 otra vez, y en match play aunque se jugara a golpes
	ld hl,03c30h		;64ea   ; los resultados, en blanco
	ld a,024h		;64ed
	ld bc,0000bh		;64ef
	call 00056h		;64f2   ; BIOS FILVRM - Fills VRAM with value
	ld hl,(0e07fh)		;64f5   ; los datos: dos 0xFE por hoyo
	ld b,007h		;64f8
vuelve_busca:		; Hacia atras hasta el septimo 0xFE
	ld a,(hl)			;64fa
	dec hl			;64fb
	cp 0feh		;64fc
	jr nz,vuelve_busca		;64fe
	djnz vuelve_busca		;6500
	inc hl			;6502   ; el byte de detras
	inc hl			;6503
	ld (0e07fh),hl		;6504   ; 0xE07F: puntero a los datos de los hoyos en la ROM
	ld a,001h		;6507
	ld (0e0a6h),a		;6509   ; 0xE0A6: 1 en el desempate
	ld a,010h		;650c   ; el hoyo 16
	ld (0e082h),a		;650e   ; 0xE082: el hoyo que toca, 19 al acabar
	ld (0e081h),a		;6511   ; 0xE081: numero del hoyo, 1 a 18
	ld hl,0e0a1h		;6514   ; 0xE0A1: lo elegido en el menu; luego, los bits fijos del estado
	set 7,(hl)		;6517   ; desde ahora, match play
	xor a			;6519
	ld (0e074h),a		;651a   ; 0xE074: resultado del jugador que tira: golpes sobre el par, o hoyos ganados
	ld (0e09dh),a		;651d   ; 0xE09D: resultado del otro jugador
	ret			;6520
borra_hueco:		; Cuatro espacios en el panel, donde va el viento
	ld hl,03cbbh		;6521
	ld bc,00004h		;6524
	ld a,024h		;6527
	call 00056h		;6529   ; BIOS FILVRM - Fills VRAM with value
	ret			;652c
honor:		; El que ha hecho menos golpes tira primero en el hoyo siguiente
	call borra_hueco		;652d
	ld ix,(0e097h)		;6530   ; 0xE097: puntero a la tarjeta: los golpes de cada hoyo (0xE901)
	inc ix		;6534
	ld (0e097h),ix		;6536   ; la casilla del hoyo siguiente
	ld hl,0e09fh		;653a   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	call compara_golpes		;653d   ; los del 1 contra los del 2
	jr z,honor_igual		;6540   ; iguales
	jr nc,honor_2		;6542   ; menos los del 2
honor_1:		; El jugador 1
	res 0,(hl)		;6544
	bit 1,(hl)		;6546
	jr z,honor_mensaje		;6548   ; ya tira el
	res 1,(hl)		;654a
honor_cambia:		; Se cambian los datos de los dos
	call cambia_datos		;654c
	jr honor_mensaje		;654f
honor_2:		; El jugador 2
	set 0,(hl)		;6551
	bit 1,(hl)		;6553
	jr nz,honor_mensaje		;6555   ; ya tira el
	set 1,(hl)		;6557
	jr honor_cambia		;6559
honor_igual:		; Empate: lo guarda quien lo tenia
	bit 0,(hl)		;655b
	jr z,honor_1		;655d
	jr honor_2		;655f
honor_mensaje:		; En match play, de quien ha sido el hoyo
	ld hl,0e09fh		;6561   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	bit 7,(hl)		;6564
	ret z			;6566
	call compara_golpes		;6567
	jr z,honor_empate		;656a   ; de ninguno
	ld hl,0659bh		;656c   ; THIS HOLE FOR 1P
	call pinta_mensaje		;656f
	ld hl,03cb8h		;6572   ; la cifra
	ld a,(0e09fh)		;6575   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	bit 1,a		;6578
	jr nz,honor_mensaje_2		;657a   ; el jugador 2
	ld a,001h		;657c
	jr honor_cifra		;657e
honor_mensaje_2:		; 2P
	ld a,002h		;6580
honor_cifra:		; La cifra en su sitio
	call 0004dh		;6582   ; BIOS WRTVRM - Writes data in VRAM
L_6585:
	ld b,0c0h		;6585   ; segundo y medio
	call espera		;6587
	call pinta_ventaja		;658a   ; la ventaja en el panel
	ld b,0c0h		;658d
	call espera		;658f
	ret			;6592
honor_empate:		; THIS HOLE IS DRAW
	ld hl,065ach		;6593
	call pinta_mensaje		;6596
	jr L_6585		;6599

; ----------------------------------------------------------------------
; DATOS texto_hoyo_para: "THIS HOLE FOR 1P"
;   0x659b..0x65ac  (17 bytes)
DATA_texto_hoyo_para:
	defb 01dh,011h,012h,01ch,024h,011h,018h,015h,00eh,024h,00fh,018h,01bh,024h,001h,019h	; 659b  ....$....$...$..
	defb 024h	; 65ab

; ----------------------------------------------------------------------
; DATOS texto_hoyo_empate: "THIS HOLE IS DRAW"
;   0x65ac..0x65bd  (17 bytes)
DATA_texto_hoyo_empate:
	defb 01dh,011h,012h,01ch,024h,011h,018h,015h,00eh,024h,012h,01ch,024h,00dh,01bh,00ah	; 65ac  ....$....$..$...
	defb 020h	; 65bc

; ----------------------------------------------------------------------
; DATOS texto_chip_in: "CHIP IN"
;   0x65bd..0x65ce  (17 bytes)
DATA_texto_chip_in:
	defb 00ch,011h,012h,019h,024h,012h,017h,024h,024h,024h,024h,024h,024h,024h,024h,024h	; 65bd  ....$..$$$$$$$$$
	defb 024h	; 65cd

; ======================================================================
; CODIGO 0x65ce..0x665f  (145 bytes)
; ======================================================================


dentro_desde_fuera:		; Ha entrado sin pasar por el green, o se han acabado los golpes
	ld a,(0e0a2h)		;65ce   ; 0xE0A2: los golpes que se permiten: el par mas 7
	ld hl,0e071h		;65d1   ; 0xE071: golpes de este hoyo del jugador que tira
	cp (hl)			;65d4
	jr c,dentro_espera		;65d5   ; se han acabado
	ld a,(hl)			;65d7
	cp 001h		;65d8   ; de un golpe: ya saldra HOLE IN ONE
	jr z,dentro_espera		;65da
	ld hl,065bdh		;65dc   ; CHIP IN
	call pinta_mensaje		;65df
dentro_espera:		; Y se apunta
	ld b,096h		;65e2
	call espera		;65e4
	call bola_dentro		;65e7
	ld b,0c8h		;65ea
	call espera		;65ec
dentro_sigue:		; El otro jugador
	jp mira_los_dos		;65ef
hoyo_perdido:		; En match play, lo deja
	call apunta_golpes		;65f2
	jr dentro_sigue		;65f5
apunta_acabado:		; El jugador que tira ha acabado el hoyo
	ld hl,0e09fh		;65f7   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	bit 1,(hl)		;65fa   ; el jugador 2
	jr nz,apunta_acabado_2		;65fc
	set 4,(hl)		;65fe   ; acabado
	set 2,(hl)		;6600   ; y como si estuviera en el green
	ret			;6602
apunta_acabado_2:		; Lo mismo para el 2
	set 5,(hl)		;6603
	set 3,(hl)		;6605
	ret			;6607
salta_cuestas:		; Nadie va al green: se saltan los datos de las cuestas
	ld hl,(0e07fh)		;6608   ; 0xE07F: puntero a los datos de los hoyos en la ROM
salta_cuestas_byte:		; Hasta el 0xFE
	ld a,(hl)			;660b
	inc hl			;660c
	cp 0feh		;660d
	jr nz,salta_cuestas_byte		;660f
	ld (0e07fh),hl		;6611   ; 0xE07F: puntero a los datos de los hoyos en la ROM
	jp hoyo_acabado		;6614
pinta_numeros:		; El hoyo, el par y los metros en el panel
	ld a,(0e081h)		;6617   ; 0xE081: numero del hoyo, 1 a 18
	cp 00ah		;661a
	jr c,numeros_hoyo		;661c   ; una cifra
	sub 00ah		;661e   ; del 10 en adelante
	ld hl,03c26h		;6620
	push af			;6623
	ld a,061h		;6624   ; el 1
	call 0004dh		;6626   ; BIOS WRTVRM - Writes data in VRAM
	pop af			;6629
numeros_hoyo:		; La cifra del hoyo
	ld hl,03c27h		;662a
	add a,060h		;662d
	call 0004dh		;662f   ; BIOS WRTVRM - Writes data in VRAM
	ld a,(0e07eh)		;6632   ; el par, 3, 4 o 5
	ld hl,03c67h		;6635
	add a,060h		;6638
	call 0004dh		;663a   ; BIOS WRTVRM - Writes data in VRAM
	ld ix,0f003h		;663d   ; las tres cifras de los metros
	ld a,(ix+000h)		;6641
	ld hl,03c43h		;6644   ; su sitio en el panel
	add a,060h		;6647
	call 0004dh		;6649   ; BIOS WRTVRM - Writes data in VRAM
	ld a,(ix+001h)		;664c
	add a,060h		;664f
	inc hl			;6651
	call 0004dh		;6652   ; BIOS WRTVRM - Writes data in VRAM
	ld a,(ix+002h)		;6655
	add a,060h		;6658
	inc hl			;665a
	call 0004dh		;665b   ; BIOS WRTVRM - Writes data in VRAM
	ret			;665e

; ----------------------------------------------------------------------
; DATOS textos_terreno: "INTO BUNKER", "ON FAIRWAY", "ON ROUGH" y "UNDER TREE"
;   0x665f..0x668a  (43 bytes)
DATA_textos_terreno:
	defb 012h,017h,01dh,018h,024h,00bh,01eh,017h,014h,00eh,01bh,07ah	; 665f  ....$......z
	defb 018h,017h,024h,00fh,00ah,012h,01bh,020h,00ah,022h,07ah	; 666b  ..$.... ."z
	defb 018h,017h,024h,01bh,018h,01eh,010h,011h,07ah	; 6676  ..$.....z
	defb 01eh,017h,00dh,00eh,01bh,024h,01dh,01bh,00eh,00eh,07ah	; 667f  .....$....z

; ======================================================================
; CODIGO 0x668a..0x66c6  (60 bytes)
; ======================================================================


mensaje_terreno:		; Donde ha caido la bola: bunker, calle, rough o arbol
	ld hl,03caah		;668a
	ld a,(0e06ah)		;668d   ; 0xE06A: donde esta la bola: 1 bunker, 2 agua, 3 calle, 4 rough, 5 tronco, 6 copa, 7 salida o green, 8 negro
	cp 001h		;6690   ; un bunker
	jr nz,terreno_calle		;6692
	ld ix,0665fh		;6694   ; INTO BUNKER
	jr terreno_pinta		;6698
terreno_calle:		; La calle
	cp 003h		;669a
	jr nz,terreno_rough		;669c
	ld ix,0666bh		;669e   ; ON FAIRWAY
	jr terreno_pinta		;66a2
terreno_rough:		; El rough
	cp 004h		;66a4
	jr nz,terreno_arbol		;66a6
	ld ix,06676h		;66a8   ; ON ROUGH
	jr terreno_pinta		;66ac
terreno_arbol:		; Un tronco
	cp 005h		;66ae
	jr nz,terreno_copa		;66b0
terreno_bajo_arbol:		; UNDER TREE
	ld ix,0667fh		;66b2
	jr terreno_pinta		;66b6
terreno_copa:		; O una copa
	cp 006h		;66b8
	jr z,terreno_bajo_arbol		;66ba
	ret			;66bc
terreno_pinta:		; Segundo y medio, y se queda puesto
	call pinta_texto		;66bd
	ld b,0c8h		;66c0
	call espera		;66c2
	ret			;66c5

; ----------------------------------------------------------------------
; DATOS texto_hoyo_en_uno: "HOLE IN ONE"
;   0x66c6..0x66d7  (17 bytes)
DATA_texto_hoyo_en_uno:
	defb 011h,018h,015h,00eh,024h,012h,017h,024h,018h,017h,00eh,024h,024h,024h,024h,024h	; 66c6  ....$..$...$$$$$
	defb 024h	; 66d6

; ----------------------------------------------------------------------
; DATOS texto_felicidades: "CONGRATULATIONS"
;   0x66d7..0x66e8  (17 bytes)
DATA_texto_felicidades:
	defb 00ch,018h,017h,010h,01bh,00ah,01dh,01eh,015h,00ah,01dh,012h,018h,017h,01ch,024h	; 66d7  ...............$
	defb 024h	; 66e7

; ======================================================================
; CODIGO 0x66e8..0x673d  (85 bytes)
; ======================================================================


hoyo_en_uno:		; HOLE IN ONE y CONGRATULATIONS
	ld hl,066c6h		;66e8   ; HOLE IN ONE
	call pinta_mensaje		;66eb
	ld b,0c8h		;66ee   ; segundo y medio
	call espera		;66f0
	ld hl,066d7h		;66f3   ; CONGRATULATIONS
	call pinta_mensaje		;66f6
	ld b,0c8h		;66f9   ; y otro segundo y medio
	call espera		;66fb
	ret			;66fe
ya_perdido:		; En match play, sale con acarreo si el otro ya acabo con menos golpes
	ld a,(0e09fh)		;66ff   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	bit 7,a		;6702
	ret z			;6704   ; no es match play
	and 030h		;6705
	ret z			;6707   ; no ha acabado ninguno
	ld a,(0e09eh)		;6708   ; 0xE09E: golpes del otro jugador
	cp (hl)			;670b   ; los suyos contra los de aqui
	ret			;670c
mira_ventaja:		; En match play se acaba en cuanto la ventaja no se puede remontar
	ld hl,0e09fh		;670d   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	bit 7,(hl)		;6710
	ret z			;6712   ; no es match play
	ld a,(0e082h)		;6713   ; 0xE082: el hoyo que toca, 19 al acabar
	ld b,a			;6716   ; el hoyo que toca
	ld a,(0e0a5h)		;6717   ; 0xE0A5: la ventaja en match play, sin signo
	add a,b			;671a
	cp 013h		;671b   ; ventaja y hoyo: 19 es que aun se puede empatar
	ret z			;671d
	ret c			;671e
	jp ganador		;671f   ; ya no: hay ganador
fin_y_espera:		; GAME OVER y a esperar el boton
	ld hl,0673dh		;6722
	call pinta_mensaje		;6725
	xor a			;6728   ; con cualquiera de los dos mandos
	ld (0e0a9h),a		;6729   ; 0xE0A9: 0 en los menus: valen los dos mandos a la vez
fin_espera:		; Hasta que se pulse
	call lee_mandos		;672c
	ld a,(0e008h)		;672f   ; 0xE008: botones: bit 0 el 1 (espacio, Z, A), bit 1 el 2 (X, B)
	jr z,fin_espera		;6732
	call apaga_pantalla		;6734   ; pantalla apagada
	ld sp,0f000h		;6737   ; la pila desde el principio
	jp fin_partida		;673a

; ----------------------------------------------------------------------
; DATOS texto_fin: "GAME OVER"
;   0x673d..0x674e  (17 bytes)
DATA_texto_fin:
	defb 040h,03ah,046h,03eh,024h,048h,04fh,03eh,04bh,024h,024h,024h,024h,024h,024h,024h	; 673d  @:F>$HO>K$$$$$$$
	defb 024h	; 674d

; ======================================================================
; CODIGO 0x674e..0x6809  (187 bytes)
; ======================================================================


espera_interrupcion:		; Enciende la interrupcion, espera una y vuelve al que llamo con la pila limpia
	ld a,0c3h		;674e   ; el codigo de `jp`
	ld (0fd9ah),a		;6750   ; en H.KEYI
	ld hl,interrupcion		;6753   ; y adonde
	ld (0fd9bh),hl		;6756
	ex (sp),hl			;6759   ; HL = quien llamo
	ld (0e0aah),hl		;675a   ; 0xE0AA: por donde seguir tras la interrupcion
	ld bc,0e201h		;675d   ; R1 = 0xE2: con interrupcion
	call 00047h		;6760   ; BIOS WRTVDP - Writes data in the VDP-register
	ei			;6763
espera_parada:		; Aqui se queda
	jr espera_parada		;6764
interrupcion:		; La unica interrupcion del juego: la apaga y vuelve a quien llamo a 0x674E
	ld sp,0effeh		;6766   ; la pila donde estaba
	di			;6769
	ld bc,0c201h		;676a   ; R1 = 0xC2: sin interrupcion
	call 00047h		;676d   ; BIOS WRTVDP - Writes data in the VDP-register
	ld hl,(0e0aah)		;6770   ; quien llamo
	ex (sp),hl			;6773   ; en el hueco de la pila
	ret			;6774
pide_palo:		; SELECT CLUB: arriba y abajo cambian de palo, el boton lo elige
	call suelta		;6775
	ld hl,06809h		;6778
	call pinta_mensaje		;677b   ; el mensaje
	ld a,(0e055h)		;677e   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	ld ix,06818h		;6781   ; dos letras por palo
	ld b,a			;6785
palo_busca:		; Las suyas
	inc ix		;6786
	inc ix		;6788
	djnz palo_busca		;678a
	ld a,(ix+000h)		;678c
	ld hl,03c72h		;678f   ; en el panel
	call mitad_del_que_tira		;6792   ; en la mitad del que tira
	call 0004dh		;6795   ; BIOS WRTVRM - Writes data in VRAM
	ld a,(ix+001h)		;6798
	inc hl			;679b
	call 0004dh		;679c   ; BIOS WRTVRM - Writes data in VRAM
palo_espera:		; Los mandos
	call lee_mandos		;679f
	ld a,(0e008h)		;67a2   ; 0xE008: botones: bit 0 el 1 (espacio, Z, A), bit 1 el 2 (X, B)
	and a			;67a5
	jr nz,palo_elegido		;67a6   ; elegido
	ld a,(0e007h)		;67a8   ; 0xE007: direccion pedida: 0 derecha, 2 arriba, 4 izquierda, 6 abajo, impares en diagonal, 8 ninguna
	cp 002h		;67ab   ; arriba
	jr nz,palo_abajo		;67ad
	call suena_cambio		;67af   ; suena
	ld a,(0e055h)		;67b2   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	inc a			;67b5   ; el siguiente
	cp 00eh		;67b6   ; del W1
	jr nz,palo_pone		;67b8
	ld a,001h		;67ba   ; al putter
palo_pone:		; Lo pinta
	ld (0e055h),a		;67bc   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	jr pide_palo		;67bf
palo_abajo:		; Abajo
	cp 006h		;67c1
	jr nz,palo_espera		;67c3
	call suena_cambio		;67c5   ; suena
	ld a,(0e055h)		;67c8   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	dec a			;67cb   ; el anterior
	jr nz,palo_pone_2		;67cc
	ld a,00dh		;67ce   ; del putter al W1
palo_pone_2:		; Lo pinta
	ld (0e055h),a		;67d0   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	jr pide_palo		;67d3
palo_elegido:		; Pasa el nombre a las letras blancas
	call borra_mensaje		;67d5
	ld hl,03c72h		;67d8
	call mitad_del_que_tira		;67db
	call 0004ah		;67de   ; BIOS RDVRM - Reads the content of VRAM | lo que hay escrito
	sub 030h		;67e1   ; las blancas estan 48 caracteres antes
	call 0004dh		;67e3   ; BIOS WRTVRM - Writes data in VRAM
	inc hl			;67e6
	call 0004ah		;67e7   ; BIOS RDVRM - Reads the content of VRAM
	sub 030h		;67ea   ; la otra letra
	call 0004dh		;67ec   ; BIOS WRTVRM - Writes data in VRAM
	call suelta		;67ef
	ret			;67f2
borra_mensaje:		; 17 espacios en la fila de los mensajes
	ld hl,03caah		;67f3
	ld a,024h		;67f6   ; el espacio
	ld bc,00011h		;67f8   ; 17 casillas
	call 00056h		;67fb   ; BIOS FILVRM - Fills VRAM with value
	ret			;67fe
pinta_mensaje:		; 17 caracteres desde HL en la fila de los mensajes
	ld de,03caah		;67ff   ; fila 5, columna 10
	ld bc,00011h		;6802   ; 17 caracteres
	call 0005ch		;6805   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ret			;6808

; ----------------------------------------------------------------------
; DATOS texto_palo: "SELECT CLUB"
;   0x6809..0x681a  (17 bytes)
DATA_texto_palo:
	defb 01ch,00eh,015h,00eh,00ch,01dh,024h,03ch,045h,04eh,03bh,024h,024h,024h,024h,024h	; 6809  ......$<EN;$$$$$
	defb 024h	; 6819

; ----------------------------------------------------------------------
; DATOS nombres_palos: Los nombres de los trece palos: PT, SW, PW, I9 a I3,
;   W5, W3 y W1 (la cifra detras)
;   0x681a..0x6834  (26 bytes)
DATA_nombres_palos:
	defb 049h,04dh	; 681a
	defb 04ch,050h	; 681c
	defb 049h,050h	; 681e
	defb 042h,039h	; 6820
	defb 042h,038h	; 6822
	defb 042h,037h	; 6824
	defb 042h,036h	; 6826
	defb 042h,035h	; 6828
	defb 042h,034h	; 682a
	defb 042h,033h	; 682c
	defb 050h,035h	; 682e
	defb 050h,033h	; 6830
	defb 050h,031h	; 6832

; ======================================================================
; CODIGO 0x6834..0x69bc  (392 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== LA BOLA EN PANTALLA =====
; ----------------------------------------------------------------------
pinta_bola:		; Las bolas en el suelo: la del que tira y la del otro
	push ix		;6834
	push hl			;6836
	ld hl,(0e056h)		;6837   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ld a,(0e058h)		;683a   ; 0xE058: dibujo de la bola: el tamano segun la altura
	ld ix,0ee00h		;683d   ; 0xEE00: los atributos de los sprites en RAM: 0 la bola
	ld (ix+000h),l		;6841   ; su fila
	ld (ix+001h),h		;6844   ; su columna
	ld (ix+002h),a		;6847   ; su dibujo
	ld (ix+003h),00fh		;684a   ; blanca
	ld hl,(0e09bh)		;684e   ; 0xE09B: la bola del otro jugador (fila, columna)
	ld (ix+014h),l		;6851   ; la del otro
	ld (ix+015h),h		;6854
	ld (ix+016h),000h		;6857   ; del tamano de siempre
	ld (ix+017h),009h		;685b   ; roja
	call cambia_colores		;685f
	call manda_sprites		;6862
	pop hl			;6865
	pop ix		;6866
	ret			;6868
cambia_colores:		; Si tira el jugador 2, la suya es la roja
	ld a,(0e09fh)		;6869   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	bit 1,a		;686c
	ret z			;686e   ; tira el 1
	ld (ix+003h),009h		;686f   ; roja
	ld (ix+017h),00fh		;6873   ; la del otro, blanca
	ret			;6877
pinta_bola_aire:		; La bola a su altura, y la sombra en el suelo
	push ix		;6878
	push hl			;687a
	sub (hl)			;687b   ; la fila menos la altura
	ld ix,0ee00h		;687c   ; 0xEE00: los atributos de los sprites en RAM: 0 la bola
	ld (ix+000h),a		;6880
	ld a,(hl)			;6883   ; la altura
	ld h,000h		;6884
	ld l,a			;6886
	ld a,006h		;6887   ; un tamano cada seis puntos
	call divide		;6889
	sla l		;688c   ; cuatro caracteres por dibujo
	sla l		;688e
	ld a,l			;6890
	ld (ix+002h),a		;6891   ; el dibujo
	add a,028h		;6894   ; la sombra, 0x28 mas alla
	ld (ix+00eh),a		;6896
	ld a,(0e057h)		;6899   ; las dos en la misma columna
	ld (ix+001h),a		;689c
	ld (ix+00dh),a		;689f
	ld a,(0e056h)		;68a2   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ld (ix+00ch),a		;68a5   ; la sombra, en el suelo
	ld (ix+00fh),001h		;68a8   ; negra
	ld (ix+003h),00fh		;68ac   ; blanca
	ld hl,(0e06bh)		;68b0   ; 0xE06B: el hoyo: fila (y la columna en 0xE06C)
	ld (ix+010h),l		;68b3   ; la bandera
	ld (ix+011h),h		;68b6
	ld (ix+012h),04ch		;68b9   ; su dibujo
	ld (ix+013h),00ah		;68bd   ; amarilla
	ld (ix+017h),009h		;68c1   ; la del otro
	call cambia_colores		;68c5
	call manda_sprites		;68c8
	pop hl			;68cb
	pop ix		;68cc
	ret			;68ce
propone:		; La direccion al hoyo, su distancia y el palo que propone el juego
	ld a,001h		;68cf   ; arriba a la derecha
	ld hl,0e084h		;68d1   ; 0xE084: por donde cae el hoyo: 1 arriba a la derecha, 2 arriba a la izquierda, 3 y 4 abajo
	ld (hl),a			;68d4
	ld a,(0e06ch)		;68d5   ; 0xE06C: columna del hoyo
	ld b,a			;68d8
	ld a,(0e057h)		;68d9   ; 0xE057: columna de la bola
	sub b			;68dc
	jr nc,propone_izquierda		;68dd   ; el hoyo esta a la izquierda
	neg		;68df   ; a la derecha, en positivo
	jr propone_filas		;68e1
propone_izquierda:		; Uno mas
	inc (hl)			;68e3
propone_filas:		; Y las filas
	ld (0e085h),a		;68e4   ; 0xE085: columnas que faltan hasta el hoyo
	ld a,(0e06bh)		;68e7   ; 0xE06B: el hoyo: fila (y la columna en 0xE06C)
	ld b,a			;68ea
	ld a,(0e056h)		;68eb   ; 0xE056: fila de la bola (y la columna en 0xE057)
	sub b			;68ee
	jr nc,propone_distancia		;68ef   ; el hoyo esta mas arriba
	inc (hl)			;68f1   ; mas abajo: dos mas
	inc (hl)			;68f2
	neg		;68f3   ; en positivo
propone_distancia:		; La raiz de la suma de los cuadrados
	ld (0e086h),a		;68f5   ; 0xE086: filas que faltan hasta el hoyo
	ld h,a			;68f8
	ld e,a			;68f9
	call multiplica		;68fa   ; filas al cuadrado
	push hl			;68fd
	ld a,(0e085h)		;68fe   ; 0xE085: columnas que faltan hasta el hoyo
	ld h,a			;6901
	ld e,a			;6902
	call multiplica		;6903   ; columnas al cuadrado
	pop de			;6906
	add hl,de			;6907   ; la suma
	call raiz		;6908   ; y su raiz
	ld (0e089h),a		;690b   ; 0xE089: distancia al hoyo en puntos
	ld a,(0e086h)		;690e   ; 0xE086: filas que faltan hasta el hoyo
	ld h,a			;6911
	ld l,000h		;6912
	ld a,(0e085h)		;6914   ; 0xE085: columnas que faltan hasta el hoyo
	call divide		;6917   ; filas * 256 / columnas
	ld (0e087h),hl		;691a   ; 0xE087: filas entre columnas, en 256avos: la pendiente
	ld c,001h		;691d
	ld d,000h		;691f   ; 0x006C: tangente de 23 grados
	ld e,06ch		;6921
	and a			;6923
	sbc hl,de		;6924
	jr c,propone_sector		;6926   ; casi horizontal
	ld hl,(0e087h)		;6928   ; 0xE087: filas entre columnas, en 256avos: la pendiente
	ld d,002h		;692b   ; 0x0268: tangente de 67 grados
	ld e,068h		;692d
	and a			;692f
	inc c			;6930
	sbc hl,de		;6931
	jr c,propone_sector		;6933   ; en diagonal
	inc c			;6935   ; casi vertical
propone_sector:		; Solo ocho direcciones
	ld a,c			;6936
	ld (0e08bh),a		;6937   ; 0xE08B: sector: 1 casi horizontal, 2 en diagonal, 3 casi vertical
	ld a,(0e084h)		;693a   ; 0xE084: por donde cae el hoyo: 1 arriba a la derecha, 2 arriba a la izquierda, 3 y 4 abajo
	ld d,a			;693d
	ld b,a			;693e
	ld hl,069c8h		;693f   ; la horizontal de cada cuadrante
propone_base:		; La del suyo
	inc hl			;6942
	djnz propone_base		;6943
	ld c,(hl)			;6945
	ld a,(0e08bh)		;6946   ; 0xE08B: sector: 1 casi horizontal, 2 en diagonal, 3 casi vertical
	cp 001h		;6949
	jr z,propone_horizontal		;694b   ; horizontal: ya esta
	ld e,009h		;694d   ; nueve direcciones por sector
	bit 1,d		;694f   ; hacia arriba o hacia abajo
	jr nz,propone_gira		;6951
	push af			;6953
	ld a,e			;6954
	neg		;6955
	ld e,a			;6957   ; al reves
	pop af			;6958
propone_gira:		; Una vez en diagonal, dos en vertical
	dec a			;6959
	ld b,a			;695a
	ld a,c			;695b
propone_gira_mas:		; Nueve mas
	add a,e			;695c
	djnz propone_gira_mas		;695d
	jr propone_direccion		;695f
propone_horizontal:		; Tal cual
	ld a,c			;6961
propone_direccion:		; La direccion propuesta
	ld (0e05ah),a		;6962   ; 0xE05A: direccion a la que apunta el jugador, 1 a 76
	ld a,(0e055h)		;6965   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	cp 00fh		;6968   ; en el green, nada mas
	ret z			;696a
	ld a,(0e0b3h)		;696b   ; 0xE0B3: 1 si se arranco con SELECT: se guarda el ultimo palo
	and a			;696e
	jr z,propone_palo		;696f   ; se arranco sin SELECT
	ld hl,0e0b4h		;6971   ; 0xE0B4: el ultimo palo del jugador 1
	call mitad_del_que_tira		;6974   ; el del jugador que tira
	ld a,(hl)			;6977   ; el ultimo palo que uso
	ld (0e055h),a		;6978   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	ret			;697b
propone_palo:		; El primero que llega
	ld ix,069bch		;697c
	ld b,00dh		;6980   ; trece palos
	ld c,000h		;6982
	ld a,(0e089h)		;6984   ; 0xE089: distancia al hoyo en puntos
propone_palo_mira:		; Uno
	ld d,(ix+000h)		;6987
	inc ix		;698a
	inc c			;698c
	cp d			;698d   ; no llega
	jr c,propone_palo_tope		;698e
	djnz propone_palo_mira		;6990   ; el siguiente
propone_palo_tope:		; Como mucho el 13
	ld a,c			;6992
	cp 00eh		;6993
	jr c,propone_palo_pone		;6995
	ld a,00dh		;6997
propone_palo_pone:		; Y en un bunker, siempre el SW
	ld (0e055h),a		;6999   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	ld a,(0e06ah)		;699c   ; 0xE06A: donde esta la bola: 1 bunker, 2 agua, 3 calle, 4 rough, 5 tronco, 6 copa, 7 salida o green, 8 negro
	dec a			;699f
	jr nz,propone_hoyo_raro		;69a0   ; no esta en un bunker
	ld a,002h		;69a2   ; el SW
	ld (0e055h),a		;69a4   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
propone_hoyo_raro:		; En los hoyos 6 y 11 el primer golpe apunta a otro lado
	ld a,(0e081h)		;69a7   ; 0xE081: numero del hoyo, 1 a 18
	cp 006h		;69aa   ; el 6
	jr z,L_69B1		;69ac
	cp 00bh		;69ae   ; el 11
	ret nz			;69b0
L_69B1:
	ld a,(0e071h)		;69b1   ; 0xE071: golpes de este hoyo del jugador que tira
	dec a			;69b4
	ret nz			;69b5   ; solo el primer golpe
	ld a,01dh		;69b6   ; la 29: arriba a la derecha
	ld (0e05ah),a		;69b8   ; 0xE05A: direccion a la que apunta el jugador, 1 a 76
	ret			;69bb

; ----------------------------------------------------------------------
; DATOS distancias_palos: Hasta que distancia al hoyo se propone cada palo, en
;   puntos
;   0x69bc..0x69c9  (13 bytes)
DATA_distancias_palos:
	defb 00eh,017h,01bh,029h,02dh,032h,037h,03ah,040h,049h,056h,05fh,069h	; 69bc  ...)-27:@IV_i

; ----------------------------------------------------------------------
; DATOS rumbos_base: La direccion horizontal de la que se parte en cada
;   cuadrante: 38, 1, 39, 76
;   0x69c9..0x69cd  (4 bytes)
DATA_rumbos_base:
	defb 026h,001h,027h,04ch	; 69c9

; ======================================================================
; CODIGO 0x69cd..0x69f9  (44 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== SONIDO =====
; ----------------------------------------------------------------------
suena:		; El sonido A: sus 14 registros al PSG; la envolvente lo apaga sola
	ld b,a			;69cd
	push af			;69ce
	ld hl,069ebh		;69cf   ; la tabla empieza en 0x69F9
	ld de,0000eh		;69d2   ; 14 bytes por sonido
suena_busca:		; El suyo
	add hl,de			;69d5
	djnz suena_busca		;69d6
	ld b,00eh		;69d8
	ld c,000h		;69da   ; desde el registro 0
suena_registro:		; Un registro
	push bc			;69dc
	push hl			;69dd
	ld a,c			;69de
	ld e,(hl)			;69df   ; su valor
	call 00093h		;69e0   ; BIOS WRTPSG - Writes data to PSG-register
	pop hl			;69e3
	inc hl			;69e4
	pop bc			;69e5   ; el siguiente
	inc c			;69e6
	djnz suena_registro		;69e7
	pop af			;69e9
	cp 001h		;69ea   ; el del golpe
	ret nz			;69ec
	ld a,(0e055h)		;69ed   ; cambia con el palo
	sra a		;69f0   ; el ruido, mas grave cuanto mas largo
	ld e,a			;69f2
	ld a,006h		;69f3   ; el registro 6, el periodo del ruido
	call 00093h		;69f5   ; BIOS WRTPSG - Writes data to PSG-register
	ret			;69f8

; ----------------------------------------------------------------------
; DATOS sonidos: Los siete sonidos: los registros 0-13 del PSG de cada uno
;   0x69f9..0x6a5b  (98 bytes)
DATA_sonidos:
	defb 0c8h,001h,000h,003h,000h,002h,007h,087h,030h,030h,030h,089h,003h,00fh	; 69f9  ........000...
	defb 000h,000h,000h,000h,000h,000h,003h,080h,030h,030h,030h,06ch,01bh,000h	; 6a07  ........000l..
	defb 0ffh,000h,063h,000h,03bh,000h,002h,090h,011h,011h,011h,050h,000h,000h	; 6a15  ..c.;......P..
	defb 000h,000h,000h,000h,000h,000h,002h,087h,030h,030h,030h,046h,000h,000h	; 6a23  ........000F..
	defb 060h,005h,060h,000h,05fh,005h,000h,0b0h,010h,010h,010h,046h,009h,000h	; 6a31  `.`._......F..
	defb 037h,000h,037h,000h,037h,000h,002h,0b8h,010h,010h,010h,05bh,001h,001h	; 6a3f  7.7.7......[..
	defb 00ah,000h,070h,000h,02ch,000h,000h,0b8h,010h,010h,010h,005h,000h,001h	; 6a4d  ..p.,.........

; ======================================================================
; CODIGO 0x6a5b..0x6b2d  (210 bytes)
; ======================================================================


suena_boton:		; El sonido 6
	ld a,006h		;6a5b
	call suena		;6a5d
	ret			;6a60
suena_cambio:		; El sonido 7
	ld a,007h		;6a61
	call suena		;6a63
	ret			;6a66
apaga_pantalla:		; R1 = 0x82
	ld b,082h		;6a67
pone_r1:		; B al registro 1
	ld c,001h		;6a69
	call 00047h		;6a6b   ; BIOS WRTVDP - Writes data in the VDP-register
	ret			;6a6e
enciende_pantalla:		; R1 = 0xC2
	ld b,0c2h		;6a6f
	jr pone_r1		;6a71

; ----------------------------------------------------------------------
; ===== LA FLECHA =====
; ----------------------------------------------------------------------
parte_direccion:		; De la direccion (1 a 76) al cuadrante y al angulo (1 a 19)
	ld b,000h		;6a73
	ld a,(0e059h)		;6a75   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
parte_cuadrante:		; Un cuadrante menos
	inc b			;6a78
	sub 013h		;6a79   ; 19 direcciones
	jr c,parte_angulo		;6a7b
	jr z,parte_angulo		;6a7d
	jr parte_cuadrante		;6a7f   ; todavia hay mas
parte_angulo:		; Lo que sobra
	add a,013h		;6a81
	bit 0,b		;6a83   ; los cuadrantes pares van al reves
	jr nz,parte_guarda		;6a85
	ld d,a			;6a87
	ld a,014h		;6a88   ; 20 menos el angulo
	sub d			;6a8a
parte_guarda:		; El angulo
	ld (0e05ch),a		;6a8b   ; 0xE05C: angulo dentro del cuadrante, 1 a 19 (1 horizontal, 19 vertical)
	ld a,b			;6a8e
	ld (0e05bh),a		;6a8f   ; 0xE05B: cuadrante de la direccion, 1 a 4
	ret			;6a92
dibuja_flecha:		; Dibuja la flecha de la direccion 0xE059 con la rutina de lineas, en cuatro caracteres libres, y la deja en 0xE600 lista para un sprite
	call parte_direccion		;6a93
	ld hl,022a8h		;6a96   ; los caracteres 0x55 y 0x56 del primer tercio
	ld bc,00010h		;6a99   ; llenos
	ld a,0ffh		;6a9c
	call 00056h		;6a9e   ; BIOS FILVRM - Fills VRAM with value
	ld hl,023a8h		;6aa1   ; y los 0x75 y 0x76
	ld bc,00010h		;6aa4
	ld a,0ffh		;6aa7
	call 00056h		;6aa9   ; BIOS FILVRM - Fills VRAM with value
	ld a,(0e05bh)		;6aac   ; 0xE05B: cuadrante de la direccion, 1 a 4
	ld hl,06b33h		;6aaf   ; de donde sale
	call flecha_par		;6ab2
	ld (0e012h),de		;6ab5   ; 0xE012: el otro extremo de la linea (fila y columna)
	ld hl,06b3bh		;6ab9   ; cuanto mide
	ld a,(0e05ch)		;6abc   ; 0xE05C: angulo dentro del cuadrante, 1 a 19 (1 horizontal, 19 vertical)
	call flecha_par		;6abf
	ld hl,l6b2ch		;6ac2   ; hacia que lado
	call flecha_signo		;6ac5
	ld a,(0e013h)		;6ac8   ; 0xE013: columna del otro extremo
	bit 0,(hl)		;6acb
	jr z,flecha_izquierda		;6acd   ; a la izquierda
	add a,d			;6acf   ; a la derecha
	jr flecha_filas		;6ad0
flecha_izquierda:		; Restando
	sub d			;6ad2
flecha_filas:		; El otro extremo
	ld (0e011h),a		;6ad3   ; 0xE011: columna de ese extremo
	ld hl,06b30h		;6ad6   ; y si sube o baja
	call flecha_signo		;6ad9
	ld a,(0e012h)		;6adc   ; 0xE012: el otro extremo de la linea (fila y columna)
	bit 0,(hl)		;6adf
	jr z,flecha_sube		;6ae1   ; sube
	add a,e			;6ae3   ; baja
	jr flecha_linea		;6ae4
flecha_sube:		; Restando
	sub e			;6ae6
flecha_linea:		; La linea
	ld (0e010h),a		;6ae7   ; 0xE010: un extremo de la linea (fila y columna)
	call linea		;6aea
	ld hl,022a8h		;6aed   ; los dos caracteres de arriba
	ld de,0e600h		;6af0   ; 0xE600: los pasos del golpe en columnas
	call flecha_lee		;6af3
	ld hl,023a8h		;6af6   ; los dos de abajo
	call flecha_lee		;6af9
	ld b,008h		;6afc   ; un sprite va por columnas: se cambian los dos de en medio
	ld hl,0e608h		;6afe   ; el segundo caracter
	ld de,0e610h		;6b01   ; y el tercero
flecha_cambia:		; Un byte por otro
	ld a,(hl)			;6b04
	push af			;6b05
	ld a,(de)			;6b06   ; el del tercero
	ld (hl),a			;6b07   ; al segundo
	pop af			;6b08
	ld (de),a			;6b09   ; y al reves
	inc hl			;6b0a
	inc de			;6b0b
	djnz flecha_cambia		;6b0c   ; los ocho
	ret			;6b0e
flecha_par:		; Dos bytes de la tabla HL, el par A
	ld b,a			;6b0f
flecha_par_busca:		; El suyo
	inc hl			;6b10
	inc hl			;6b11
	djnz flecha_par_busca		;6b12
	ld d,(hl)			;6b14   ; el primero, a D
	inc hl			;6b15
	ld e,(hl)			;6b16   ; el segundo, a E
	ret			;6b17
flecha_signo:		; El signo de este cuadrante
	ld a,(0e05bh)		;6b18   ; 0xE05B: cuadrante de la direccion, 1 a 4
	ld b,a			;6b1b
flecha_signo_busca:		; El suyo
	inc hl			;6b1c
	djnz flecha_signo_busca		;6b1d
	ret			;6b1f
flecha_lee:		; 16 bytes de la VRAM, al reves: la linea, encendida
	ld b,010h		;6b20
flecha_lee_byte:		; Un byte
	call 0004ah		;6b22   ; BIOS RDVRM - Reads the content of VRAM
	xor 0ffh		;6b25   ; lo apagado, encendido
	ld (de),a			;6b27
	inc hl			;6b28
	inc de			;6b29
	djnz flecha_lee_byte		;6b2a
L_6B2C:
	ret			;6b2c

; ----------------------------------------------------------------------
; DATOS signos_flecha: Si la flecha va hacia la derecha y si va hacia abajo,
;   en cada cuadrante
;   0x6b2d..0x6b35  (8 bytes)
DATA_signos_flecha:
	defb 000h,001h,001h,000h	; 6b2d
	defb 000h,000h,001h,001h	; 6b31

; ----------------------------------------------------------------------
; DATOS origen_flecha: De donde sale la flecha en cada cuadrante (columna,
;   fila)
;   0x6b35..0x6b3d  (8 bytes)
DATA_origen_flecha:
	defb 0b7h,01fh	; 6b35
	defb 0a8h,01fh	; 6b37
	defb 0a8h,010h	; 6b39
	defb 0b7h,010h	; 6b3b

; ----------------------------------------------------------------------
; DATOS puntas_flecha: Lo que mide la flecha en cada angulo (columnas, filas):
;   15 puntos de largo
;   0x6b3d..0x6b63  (38 bytes)
DATA_puntas_flecha:
	defb 00fh,000h	; 6b3d
	defb 00fh,001h	; 6b3f
	defb 00fh,003h	; 6b41
	defb 00eh,004h	; 6b43
	defb 00eh,005h	; 6b45
	defb 00eh,007h	; 6b47
	defb 00dh,008h	; 6b49
	defb 00ch,009h	; 6b4b
	defb 00bh,00ah	; 6b4d
	defb 00ah,00ah	; 6b4f
	defb 00ah,00bh	; 6b51
	defb 009h,00ch	; 6b53
	defb 008h,00dh	; 6b55
	defb 007h,00eh	; 6b57
	defb 005h,00eh	; 6b59
	defb 004h,00eh	; 6b5b
	defb 003h,00fh	; 6b5d
	defb 001h,00fh	; 6b5f
	defb 000h,00fh	; 6b61

; ----------------------------------------------------------------------
; DATOS texto_direccion: "SELECT DIRECTION"
;   0x6b63..0x6b74  (17 bytes)
DATA_texto_direccion:
	defb 01ch,00eh,015h,00eh,00ch,01dh,024h,03dh,042h,04bh,03eh,03ch,04dh,042h,048h,047h	; 6b63  ......$=BK><MBHG
	defb 024h	; 6b73

; ======================================================================
; CODIGO 0x6b74..0x6cd7  (355 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== DIRECCION, VIENTO Y FUERZA =====
; ----------------------------------------------------------------------
pide_direccion:		; SELECT DIRECTION: izquierda y derecha mueven la flecha una de 76, arriba y abajo un cuarto de vuelta
	ld hl,06b63h		;6b74
	call pinta_mensaje		;6b77   ; el mensaje
	call quita_flecha		;6b7a
direccion_flecha:		; La flecha, saliendo de la bola
	ld a,(0e05ah)		;6b7d   ; 0xE05A: direccion a la que apunta el jugador, 1 a 76
	ld (0e059h),a		;6b80   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
	call dibuja_flecha		;6b83
	ld hl,(0e056h)		;6b86   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ld de,00808h		;6b89   ; 16 columnas a la izquierda y 16 filas arriba de su centro
	and a			;6b8c
	sbc hl,de		;6b8d
	ld a,020h		;6b8f   ; el dibujo 0x20
	ld (0ee06h),a		;6b91
	ld a,001h		;6b94   ; negra
	ld (0ee07h),a		;6b96
	ld a,(0e05bh)		;6b99   ; 0xE05B: cuadrante de la direccion, 1 a 4
	cp 003h		;6b9c   ; abajo a la derecha
	jr nz,direccion_arriba_derecha		;6b9e
	ld de,01010h		;6ba0   ; 16 mas en los dos
	add hl,de			;6ba3
	jr direccion_pinta		;6ba4
direccion_arriba_derecha:		; Arriba a la derecha
	cp 002h		;6ba6
	jr nz,direccion_abajo_izquierda		;6ba8
	ld de,01000h		;6baa   ; 16 columnas mas
	add hl,de			;6bad
	jr direccion_pinta		;6bae
direccion_abajo_izquierda:		; Abajo a la izquierda
	cp 004h		;6bb0
	jr nz,direccion_pinta		;6bb2
	ld de,00010h		;6bb4   ; 16 filas mas
	add hl,de			;6bb7
direccion_pinta:		; Su sprite
	ld (0ee04h),hl		;6bb8   ; 0xEE04: sprite 1: la flecha de apuntar
	ld hl,0e600h		;6bbb   ; 0xE600: los pasos del golpe en columnas
	ld de,01900h		;6bbe   ; a los dibujos 0x20-0x23
	ld bc,00020h		;6bc1   ; 32 bytes
	call 0005ch		;6bc4   ; BIOS LDIRVM - Block transfers to VRAM from memory
	call pinta_bola		;6bc7
direccion_espera:		; Los mandos
	call lee_mandos		;6bca
	ld a,(0e008h)		;6bcd   ; 0xE008: botones: bit 0 el 1 (espacio, Z, A), bit 1 el 2 (X, B)
	and a			;6bd0
	jr nz,direccion_elegida		;6bd1   ; un boton
	ld a,(0e007h)		;6bd3   ; 0xE007: direccion pedida: 0 derecha, 2 arriba, 4 izquierda, 6 abajo, impares en diagonal, 8 ninguna
	cp 008h		;6bd6   ; nada
	jr z,direccion_espera		;6bd8
	and a			;6bda
	jr nz,direccion_izquierda		;6bdb   ; no es derecha
	call suena_cambio		;6bdd
	ld a,(0e05ah)		;6be0   ; 0xE05A: direccion a la que apunta el jugador, 1 a 76
	inc a			;6be3   ; una mas
	jr direccion_vuelta		;6be4
direccion_izquierda:		; Izquierda
	cp 004h		;6be6
	jr nz,direccion_arriba		;6be8
	call suena_cambio		;6bea
	ld a,(0e05ah)		;6bed   ; 0xE05A: direccion a la que apunta el jugador, 1 a 76
	dec a			;6bf0   ; una menos
	jr direccion_vuelta		;6bf1
direccion_arriba:		; Arriba
	cp 002h		;6bf3
	jr nz,direccion_abajo		;6bf5
	call suena_cambio		;6bf7
	ld a,(0e05ah)		;6bfa   ; 0xE05A: direccion a la que apunta el jugador, 1 a 76
	sub 013h		;6bfd   ; un cuarto de vuelta menos
	jr direccion_vuelta		;6bff
direccion_abajo:		; Abajo
	cp 006h		;6c01
	jr nz,direccion_espera		;6c03   ; en diagonal no hace nada
	call suena_cambio		;6c05
	ld a,(0e05ah)		;6c08   ; 0xE05A: direccion a la que apunta el jugador, 1 a 76
	add a,013h		;6c0b   ; un cuarto de vuelta mas
direccion_vuelta:		; De 1 a 76
	jr z,direccion_mas_76		;6c0d
	jr c,direccion_mas_76		;6c0f
	cp 04dh		;6c11   ; no se pasa
	jr c,direccion_guarda		;6c13
	sub 04ch		;6c15   ; menos 76
	jr direccion_guarda		;6c17
direccion_mas_76:		; Por debajo de 1
	add a,04ch		;6c19
direccion_guarda:		; Y a pintarla otra vez
	ld (0e05ah),a		;6c1b   ; 0xE05A: direccion a la que apunta el jugador, 1 a 76
	call suelta		;6c1e
	jp direccion_flecha		;6c21
direccion_elegida:		; El boton 2 es para volver atras
	cp 002h		;6c24
	jr nz,direccion_fin		;6c26
	ld hl,0e091h		;6c28   ; 0xE091: aviso entre rutinas: con boton 2 se vuelve atras; en el agua, ya ha botado; en el green, puede saltar
	inc (hl)			;6c2b   ; se apunta
direccion_fin:		; Sin mensaje
	call borra_mensaje		;6c2c
	ret			;6c2f
quita_flecha:		; La flecha, vacia y fuera
	ld hl,01900h		;6c30
	ld bc,00020h		;6c33
	xor a			;6c36
	call 00056h		;6c37   ; BIOS FILVRM - Fills VRAM with value
	ld a,0bfh		;6c3a
	ld (0ee04h),a		;6c3c   ; 0xEE04: sprite 1: la flecha de apuntar
	ret			;6c3f
quita_viento:		; La flecha del viento, vacia
	ld hl,01920h		;6c40
	ld bc,00020h		;6c43
	xor a			;6c46
	call 00056h		;6c47   ; BIOS FILVRM - Fills VRAM with value
	ret			;6c4a
viento_nuevo:		; Al empezar cada hoyo: direccion y velocidad del viento al azar
	ld a,016h		;6c4b   ; la "M" de metros
	ld hl,03cbeh		;6c4d
	call 0004dh		;6c50   ; BIOS WRTVRM - Writes data in VRAM
	call quita_viento		;6c53
	call azar_16		;6c56
	ld a,04ch		;6c59   ; 76 direcciones
	call divide		;6c5b
	inc a			;6c5e   ; de 1 a 76
	ld (0e059h),a		;6c5f   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
	ld (0e08fh),a		;6c62   ; 0xE08F: direccion del viento, 1 a 76; en el green, la de la cuesta
	call dibuja_flecha		;6c65   ; su flecha, igual que la de apuntar
	ld h,0d8h		;6c68   ; en el panel, columna 216
	ld l,000h		;6c6a
	ld a,024h		;6c6c   ; el dibujo 0x24
	ld (0ee0ah),a		;6c6e
	ld a,00fh		;6c71   ; blanca
	ld (0ee0bh),a		;6c73
	ld a,(0e05bh)		;6c76   ; 0xE05B: cuadrante de la direccion, 1 a 4
	ld (0e061h),a		;6c79   ; 0xE061: cuadrante del viento (no se vuelve a leer)
	ld de,00000h		;6c7c
	cp 003h		;6c7f   ; abajo a la derecha
	jr nz,viento_arriba_derecha		;6c81
	ld de,01010h		;6c83   ; 16 mas en los dos
	jr viento_pinta		;6c86
viento_arriba_derecha:		; Arriba a la derecha
	cp 002h		;6c88
	jr nz,viento_abajo_izquierda		;6c8a
	ld de,01000h		;6c8c   ; 16 columnas mas
	jr viento_pinta		;6c8f
viento_abajo_izquierda:		; Abajo a la izquierda
	cp 004h		;6c91
	jr nz,viento_pinta		;6c93
	ld de,00010h		;6c95   ; 16 filas mas
viento_pinta:		; Su sprite
	add hl,de			;6c98
	ld (0ee08h),hl		;6c99   ; 0xEE08: sprite 2: la flecha del viento
	ld hl,0e600h		;6c9c   ; 0xE600: los pasos del golpe en columnas
	ld de,01920h		;6c9f   ; a los dibujos 0x24-0x27
	ld bc,00020h		;6ca2
	call 0005ch		;6ca5   ; BIOS LDIRVM - Block transfers to VRAM from memory
	call pinta_bola		;6ca8
	ld a,(0e05ch)		;6cab   ; 0xE05C: angulo dentro del cuadrante, 1 a 19 (1 horizontal, 19 vertical)
	ld (0e060h),a		;6cae   ; 0xE060: angulo del viento dentro de su cuadrante (no se vuelve a leer)
	call azar_16		;6cb1   ; un numero al azar
	ld a,064h		;6cb4   ; de 0 a 99
	call divide		;6cb6
	ld h,000h		;6cb9
	ld l,a			;6cbb
	ld a,00ah		;6cbc   ; entre diez
	call divide		;6cbe
	ld d,l			;6cc1   ; las unidades mandan en el vuelo
	ld hl,03cbdh		;6cc2
	call 0004dh		;6cc5   ; BIOS WRTVRM - Writes data in VRAM | las decimas solo se ven
	dec hl			;6cc8
	ld a,013h		;6cc9   ; el punto
	call 0004dh		;6ccb   ; BIOS WRTVRM - Writes data in VRAM
	ld a,d			;6cce
	ld (0e062h),a		;6ccf   ; de 0 a 9
	dec hl			;6cd2
	call 0004dh		;6cd3   ; BIOS WRTVRM - Writes data in VRAM | y la cifra
	ret			;6cd6

; ----------------------------------------------------------------------
; DATOS texto_fuerza: "SELECT POWER"
;   0x6cd7..0x6ce8  (17 bytes)
DATA_texto_fuerza:
	defb 01ch,00eh,015h,00eh,00ch,01dh,024h,049h,048h,050h,03eh,04bh,024h,024h,024h,024h	; 6cd7  ......$IHP>K$$$$
	defb 024h	; 6ce7

; ======================================================================
; CODIGO 0x6ce8..0x6eb8  (464 bytes)
; ======================================================================


pide_fuerza:		; SELECT POWER: la barra sube y baja sola; el boton la para. Mientras, izquierda y derecha cambian el efecto
	ld hl,06cd7h		;6ce8
	call pinta_mensaje		;6ceb   ; el mensaje
	ld a,(0e055h)		;6cee   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	cp 00fh		;6cf1
	jr z,L_6D00		;6cf3   ; en el green no hay efecto
	ld hl,007e8h		;6cf5   ; el color del dibujo del efecto
	ld bc,00008h		;6cf8
	ld a,04fh		;6cfb   ; azul oscuro sobre blanco
	call 00056h		;6cfd   ; BIOS FILVRM - Fills VRAM with value
L_6D00:
	ld a,003h		;6d00   ; recto
	ld (0e090h),a		;6d02   ; 0xE090: el efecto: 1 y 2 a la izquierda, 3 recto, 4 y 5 a la derecha, 6 hacia atras
	call pinta_efecto		;6d05
	ld h,0e8h		;6d08   ; columna 232
	ld l,040h		;6d0a   ; fila 64
	ld (0e002h),hl		;6d0c   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	ld b,078h		;6d0f   ; 120 filas
fuerza_borra:		; La barra, vacia
	push bc			;6d11
	call sitio_vram		;6d12
	ld hl,(0e004h)		;6d15   ; 0xE004: donde cae ese punto en los patrones de la VRAM
	xor a			;6d18
	call 0004dh		;6d19   ; BIOS WRTVRM - Writes data in VRAM
	ld de,02000h		;6d1c
	and a			;6d1f
	sbc hl,de		;6d20
	ld a,061h		;6d22   ; rojo y negro
	call 0004dh		;6d24   ; BIOS WRTVRM - Writes data in VRAM
	ld hl,0e002h		;6d27   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	inc (hl)			;6d2a
	pop bc			;6d2b
	djnz fuerza_borra		;6d2c
	call suelta		;6d2e   ; a que se suelte
	ld hl,0e0ach		;6d31   ; 0xE0AC: cuantos efectos hay: 6, o 5 con las maderas
	ld (hl),006h		;6d34   ; seis efectos
	ld a,(0e055h)		;6d36   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	cp 00bh		;6d39   ; las maderas
	jr c,fuerza_sube		;6d3b
	dec (hl)			;6d3d   ; no tienen el de hacia atras
fuerza_sube:		; Sube
	ld b,078h		;6d3e
fuerza_sube_fila:		; Una fila, y mira los mandos
	push bc			;6d40
	call sitio_vram		;6d41
	ld hl,0e002h		;6d44   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	dec (hl)			;6d47
	ld hl,(0e004h)		;6d48   ; 0xE004: donde cae ese punto en los patrones de la VRAM
	ld a,0ffh		;6d4b   ; llena
	call 0004dh		;6d4d   ; BIOS WRTVRM - Writes data in VRAM
	call fuerza_mira		;6d50
	pop bc			;6d53
	djnz fuerza_sube_fila		;6d54
	ld b,078h		;6d56   ; y ahora baja
fuerza_baja_fila:		; Una fila
	push bc			;6d58
	ld hl,0e002h		;6d59   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	inc (hl)			;6d5c
	call sitio_vram		;6d5d
	ld hl,(0e004h)		;6d60   ; 0xE004: donde cae ese punto en los patrones de la VRAM
	xor a			;6d63   ; vacia
	call 0004dh		;6d64   ; BIOS WRTVRM - Writes data in VRAM
	call fuerza_mira		;6d67
	pop bc			;6d6a
	djnz fuerza_baja_fila		;6d6b
	jr fuerza_sube		;6d6d   ; y otra vez
fuerza_mira:		; Una espera y los mandos; con un boton no vuelve al bucle
	push bc			;6d6f
	ld b,001h		;6d70
	call espera		;6d72
	call lee_mandos		;6d75
	pop bc			;6d78
	ld a,(0e008h)		;6d79   ; 0xE008: botones: bit 0 el 1 (espacio, Z, A), bit 1 el 2 (X, B)
	and a			;6d7c
	jr z,efecto_cambia		;6d7d   ; ningun boton
	pop bc			;6d7f   ; fuera del bucle de la barra
	pop bc			;6d80
	cp 002h		;6d81   ; el boton 2
	jr nz,fuerza_elegida		;6d83
	ld hl,0e091h		;6d85   ; se vuelve a la direccion
	inc (hl)			;6d88
fuerza_elegida:		; La fila donde estaba la barra
	call borra_mensaje		;6d89
	ld de,00200h		;6d8c   ; el parpadeo, a un periodo intermedio
	ld (0e0b0h),de		;6d8f   ; 0xE0B0: periodo del parpadeo
	call suelta		;6d93
	ld a,(0e002h)		;6d96   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	ld (0e05fh),a		;6d99   ; 0xE05F: la fuerza elegida: 0 a 120 (mientras se elige, la fila de la barra)
	call quita_flecha		;6d9c
	ret			;6d9f
efecto_cambia:		; Sin boton: el efecto
	ld a,(0e007h)		;6da0   ; 0xE007: direccion pedida: 0 derecha, 2 arriba, 4 izquierda, 6 abajo, impares en diagonal, 8 ninguna
	and a			;6da3
	jr nz,efecto_anterior		;6da4   ; no es derecha
	call suena_cambio		;6da6
	ld a,(0e090h)		;6da9   ; 0xE090: el efecto: 1 y 2 a la izquierda, 3 recto, 4 y 5 a la derecha, 6 hacia atras
	inc a			;6dac   ; el siguiente
	ld hl,0e0ach		;6dad   ; 0xE0AC: cuantos efectos hay: 6, o 5 con las maderas
	cp (hl)			;6db0
	jr z,efecto_pone		;6db1   ; hasta el ultimo
	jr c,efecto_pone		;6db3
	ld a,001h		;6db5   ; y vuelta al primero
	jr efecto_pone		;6db7
efecto_anterior:		; Izquierda
	cp 004h		;6db9
	jr nz,efecto_atras		;6dbb   ; no es izquierda
	call suena_cambio		;6dbd
	ld a,(0e090h)		;6dc0   ; 0xE090: el efecto: 1 y 2 a la izquierda, 3 recto, 4 y 5 a la derecha, 6 hacia atras
	dec a			;6dc3   ; el anterior
	jr nz,efecto_pone		;6dc4
	ld a,(0e0ach)		;6dc6   ; del primero al ultimo
efecto_pone:		; Lo pinta
	ld (0e090h),a		;6dc9   ; 0xE090: el efecto: 1 y 2 a la izquierda, 3 recto, 4 y 5 a la derecha, 6 hacia atras
	call pinta_efecto		;6dcc
	call suelta		;6dcf
	ret			;6dd2
efecto_atras:		; Abajo
	cp 006h		;6dd3
	jr nz,efecto_recto		;6dd5
	ld a,(0e055h)		;6dd7   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	cp 00bh		;6dda   ; con las maderas no
	ret nc			;6ddc
	ld a,006h		;6ddd   ; hacia atras
	jr efecto_pone		;6ddf
efecto_recto:		; Arriba
	cp 002h		;6de1
	ret nz			;6de3
	ld a,003h		;6de4   ; recto
	jr efecto_pone		;6de6
pinta_efecto:		; El dibujo del efecto en el caracter que toca
	ld a,(0e055h)		;6de8   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	cp 00fh		;6deb
	ret z			;6ded   ; en el green, nada
	push bc			;6dee
	ld hl,05744h		;6def   ; ocho bytes cada uno, desde 0x574C
	ld de,00008h		;6df2   ; ocho
	ld a,(0e090h)		;6df5   ; 0xE090: el efecto: 1 y 2 a la izquierda, 3 recto, 4 y 5 a la derecha, 6 hacia atras
	ld b,a			;6df8
pinta_efecto_busca:		; El suyo
	add hl,de			;6df9
	djnz pinta_efecto_busca		;6dfa
	ld de,027e8h		;6dfc   ; el caracter 0xFD del primer tercio: fila 7, columna 29, encima de la barra
	ld bc,00008h		;6dff
	call 0005ch		;6e02   ; BIOS LDIRVM - Block transfers to VRAM from memory
	pop bc			;6e05
	ret			;6e06

; ----------------------------------------------------------------------
; ===== DOS JUGADORES =====
; ----------------------------------------------------------------------
quien_tira:		; Tira el que falta por llegar al green, o por acabar; si faltan los dos, el que esta mas lejos, y a la misma distancia el del honor
	ld hl,0e09fh		;6e07   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	bit 6,(hl)		;6e0a
	ret z			;6e0c   ; un jugador: siempre el
	ld a,(0e055h)		;6e0d   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	cp 00fh		;6e10
	jr z,quien_tira_green		;6e12   ; en el green
	ld a,(hl)			;6e14
	and 00ch		;6e15   ; quien esta ya en el green
	jr z,quien_tira_lejos		;6e17   ; ninguno
	cp 008h		;6e19   ; solo el 2: tira el 1
quien_tira_1:		; Con Z, el 1
	jr z,pone_jugador_1		;6e1b
	jr pone_jugador_2		;6e1d   ; solo el 1: tira el 2
quien_tira_green:		; Quien ha acabado
	ld a,(hl)			;6e1f
	and 030h		;6e20
	jr z,quien_tira_lejos		;6e22   ; ninguno
	cp 020h		;6e24   ; solo el 2
	jr quien_tira_1		;6e26
quien_tira_lejos:		; Las dos distancias
	call distancias		;6e28
	ld hl,0e09fh		;6e2b   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	jr nz,quien_tira_compara		;6e2e   ; no son iguales
	bit 0,(hl)		;6e30   ; el honor
	jr quien_tira_1		;6e32
quien_tira_compara:		; El que esta mas lejos
	jr nc,pone_jugador_1		;6e34
	jr pone_jugador_2		;6e36
pone_jugador_1:		; Tira el 1
	bit 1,(hl)		;6e38
	ret z			;6e3a   ; ya le tocaba
	res 1,(hl)		;6e3b
cambia_jugador:		; Con sus datos
	call cambia_datos		;6e3d
	ret			;6e40
pone_jugador_2:		; Tira el 2
	bit 1,(hl)		;6e41
	ret nz			;6e43   ; ya le tocaba
	set 1,(hl)		;6e44
	jr cambia_jugador		;6e46
cambia_datos:		; Cambia los datos de los dos: bola, golpes, resultado, terreno y distancia
	ld hl,(0e056h)		;6e48   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ld de,(0e09bh)		;6e4b   ; 0xE09B: la bola del otro jugador (fila, columna)
	ld (0e056h),de		;6e4f   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ld (0e09bh),hl		;6e53   ; 0xE09B: la bola del otro jugador (fila, columna)
	ld a,(0e071h)		;6e56   ; los golpes y el resultado
	ld h,a			;6e59
	ld a,(0e074h)		;6e5a   ; 0xE074: resultado del jugador que tira: golpes sobre el par, o hoyos ganados
	ld l,a			;6e5d
	ld de,(0e09dh)		;6e5e   ; 0xE09D: resultado del otro jugador
	ld (0e09dh),hl		;6e62   ; 0xE09D: resultado del otro jugador
	ld a,d			;6e65   ; los del otro
	ld (0e071h),a		;6e66   ; 0xE071: golpes de este hoyo del jugador que tira
	ld a,e			;6e69
	ld (0e074h),a		;6e6a   ; 0xE074: resultado del jugador que tira: golpes sobre el par, o hoyos ganados
	ld a,(0e06ah)		;6e6d   ; el terreno
	push af			;6e70
	ld a,(0e0a0h)		;6e71   ; 0xE0A0: donde esta la bola del otro
	ld (0e06ah),a		;6e74   ; 0xE06A: donde esta la bola: 1 bunker, 2 agua, 3 calle, 4 rough, 5 tronco, 6 copa, 7 salida o green, 8 negro
	pop af			;6e77
	ld (0e0a0h),a		;6e78   ; 0xE0A0: donde esta la bola del otro
	ld a,(0e0a3h)		;6e7b   ; la distancia
	push af			;6e7e
	ld a,(0e0a4h)		;6e7f   ; 0xE0A4: distancia al hoyo del otro
	ld (0e0a3h),a		;6e82   ; 0xE0A3: distancia al hoyo del que tira
	pop af			;6e85
	ld (0e0a4h),a		;6e86   ; 0xE0A4: distancia al hoyo del otro
	ret			;6e89
distancias:		; La distancia al hoyo de los dos; sale comparando la del 1 con la del 2
	call propone		;6e8a
	ld a,(0e089h)		;6e8d   ; 0xE089: distancia al hoyo en puntos
	ld (0e0a3h),a		;6e90   ; 0xE0A3: distancia al hoyo del que tira
	push af			;6e93
	ld hl,(0e056h)		;6e94   ; 0xE056: fila de la bola (y la columna en 0xE057)
	push hl			;6e97
	ld hl,(0e09bh)		;6e98   ; 0xE09B: la bola del otro jugador (fila, columna)
	ld (0e056h),hl		;6e9b   ; 0xE056: fila de la bola (y la columna en 0xE057)
	call propone		;6e9e
	pop hl			;6ea1   ; la bola, como estaba
	ld (0e056h),hl		;6ea2   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ld a,(0e089h)		;6ea5   ; 0xE089: distancia al hoyo en puntos
	ld (0e0a4h),a		;6ea8   ; 0xE0A4: distancia al hoyo del otro
	pop hl			;6eab
	ld d,a			;6eac
	ld a,(0e09fh)		;6ead   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	bit 1,a		;6eb0   ; tira el 2
	jr z,distancias_compara		;6eb2
	ex de,hl			;6eb4   ; al reves
distancias_compara:		; La del 1 menos la del 2
	ld a,h			;6eb5
	cp d			;6eb6
	ret			;6eb7

; ----------------------------------------------------------------------
; DATOS contorno_green: El contorno del green grande, 15 puntos (fila,
;   columna)
;   0x6eb8..0x6ed6  (30 bytes)
DATA_contorno_green:
	defb 078h,018h,058h,028h,048h,038h,038h,060h,038h,090h	; 6eb8  x.X(H88`8.
	defb 048h,0b8h,058h,0c8h,078h,0d8h,098h,0c8h,0a8h,0b8h	; 6ec2  H.X.x.....
	defb 0b8h,090h,0b8h,060h,0a8h,038h,098h,028h,078h,018h	; 6ecc  ...`.8.(x.

; ----------------------------------------------------------------------
; DATOS texto_pt: "PT", el palo del green
;   0x6ed6..0x6ed9  (3 bytes)
DATA_texto_pt:
	defb 019h,01dh,07ah	; 6ed6

; ======================================================================
; CODIGO 0x6ed9..0x719d  (708 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== EL GREEN =====
; ----------------------------------------------------------------------
green:		; El green de cerca, ocho veces mas grande: cuestas, bandera, bolas y a patear hasta que acaben
	xor a			;6ed9
	ld (0ee0fh),a		;6eda   ; 0xEE0F: color de la sombra
	ld (0ee13h),a		;6edd   ; sin bandera
	ld a,0bfh		;6ee0   ; las bolas, fuera
	ld (0ee00h),a		;6ee2   ; 0xEE00: los atributos de los sprites en RAM: 0 la bola
	ld (0ee14h),a		;6ee5   ; 0xEE14: sprite 5: la bola del otro
	call manda_sprites		;6ee8
	xor a			;6eeb
	ld hl,03f03h		;6eec   ; el color del sprite 0 en la VRAM
	call 0004dh		;6eef   ; BIOS WRTVRM - Writes data in VRAM
	call llena_campo		;6ef2   ; todo el campo encendido
	ld a,032h		;6ef5   ; verde claro fuera y verde medio dentro
	call pinta_campo		;6ef7
	call tapa_campo		;6efa   ; sin que se vea
	call enciende_pantalla		;6efd
	ld hl,06eb8h		;6f00   ; el contorno, siempre el mismo
	ld de,0e100h		;6f03   ; 0xE100: puntos del contorno, copiados a RAM
	ld bc,0001eh		;6f06   ; 15 puntos
	ldir		;6f09
	ld a,010h		;6f0b   ; y uno mas
	ld (0e01fh),a		;6f0d   ; 0xE01F: contador: los puntos del contorno, o los pasos hasta el siguiente frenazo en el green
	call curva		;6f10
	call limpia_green		;6f13   ; limpia el centro de golpe
	ld h,078h		;6f16   ; y rellena lo que falta hasta la curva
	ld l,03ah		;6f18
	ld (0e002h),hl		;6f1a   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	call rellena		;6f1d
	call pinta_cuestas		;6f20   ; las cuestas
	call casillas_campo		;6f23   ; y ahora aparece todo
	ld hl,(0e06bh)		;6f26   ; 0xE06B: el hoyo: fila (y la columna en 0xE06C)
	ld de,00707h		;6f29   ; el agujero, al centro del sprite
	add hl,de			;6f2c
	ld (0e06bh),hl		;6f2d   ; 0xE06B: el hoyo: fila (y la columna en 0xE06C)
	call amplia_bola		;6f30   ; la bola del que tira
	call cambia_datos		;6f33
	call amplia_bola		;6f36   ; y la del otro
	call cambia_datos		;6f39
	call pinta_bola		;6f3c
	call agujero_grande		;6f3f   ; el agujero grande
	ld ix,06ed6h		;6f42   ; PT en el panel
	ld hl,03c72h		;6f46
	call pinta_texto		;6f49
	ld hl,0e09fh		;6f4c   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	bit 6,(hl)		;6f4f
	jr z,putt		;6f51   ; un jugador
	ld hl,03c77h		;6f53   ; y en la mitad del 2
	ld ix,06ed6h		;6f56
	call pinta_texto		;6f5a
putt:		; Un golpe en el green
	ld a,00fh		;6f5d
	ld (0e055h),a		;6f5f   ; el putter del green
	call quien_tira		;6f62
	ld hl,0e071h		;6f65   ; el golpe que va a dar
	inc (hl)			;6f68
	call pinta_golpes		;6f69
	ld a,(0e0a2h)		;6f6c   ; 0xE0A2: los golpes que se permiten: el par mas 7
	ld hl,0e071h		;6f6f   ; 0xE071: golpes de este hoyo del jugador que tira
	cp (hl)			;6f72
	jp c,bola_dentro		;6f73   ; se ha pasado de los permitidos
	call ya_perdido		;6f76
	jp c,apunta_golpes		;6f79   ; en match play, ya no puede ganar el hoyo
	call da_por_buena		;6f7c   ; en match play, si se da por buena
	call suelta		;6f7f
	call propone		;6f82   ; hacia donde
	call pinta_rotulos		;6f85
	call apunta		;6f88   ; direccion y fuerza
	ld a,003h		;6f8b   ; puede saltar por encima del agujero
	ld (0e091h),a		;6f8d   ; 0xE091: aviso entre rutinas: con boton 2 se vuelve atras; en el agua, ya ha botado; en el green, puede saltar
	call suena		;6f90   ; suena
	ld a,0b8h		;6f93   ; de la barra a la fuerza: 184 menos la fila
	ld hl,0e05fh		;6f95   ; 0xE05F: la fuerza elegida: 0 a 120 (mientras se elige, la fila de la barra)
	sub (hl)			;6f98
	ld h,a			;6f99
	call pasos_del_angulo		;6f9a   ; de puntos a pasos
	call sentido		;6f9d
	call hace_pasos		;6fa0   ; los pasos, uno a uno
	ld ix,0e600h		;6fa3   ; en columnas
	ld iy,0e700h		;6fa7   ; y en filas
	ld a,(0e067h)		;6fab   ; 0xE067: los pasos del golpe
	and a			;6fae
	jr nz,putt_empieza		;6faf   ; por lo menos uno
	inc a			;6fb1
putt_empieza:		; Los pasos, a B
	ld b,a			;6fb2
	xor a			;6fb3
	ld (0e07bh),a		;6fb4   ; 0xE07B: contador de uso general: matas del borde, pasos hasta salir del agua, sumas de la tarjeta, bola en el agujero
	ld a,00ch		;6fb7   ; 12 pasos por la cuesta
	ld (0e092h),a		;6fb9   ; 0xE092: pasos sobre una cuesta hasta el siguiente tiron
	ld a,(0e067h)		;6fbc   ; 0xE067: los pasos del golpe
	sra a		;6fbf   ; un freno cada ocho pasos
	sra a		;6fc1
	sra a		;6fc3
	and 01fh		;6fc5
	ld d,a			;6fc7
	ld a,009h		;6fc8   ; 9 menos los pasos entre ocho: cuanto mas fuerte, menos espera
	sub d			;6fca
	jr nc,putt_freno		;6fcb   ; no baja de cero
	xor a			;6fcd
putt_freno:		; De 0 a 9
	ld (0e062h),a		;6fce   ; 0xE062: la velocidad del viento; en el green, los pasos que lleva frenando la bola
	ld a,008h		;6fd1   ; ocho pasos
	ld (0e01fh),a		;6fd3   ; 0xE01F: contador: los puntos del contorno, o los pasos hasta el siguiente frenazo en el green
putt_paso:		; Un paso de la bola
	push bc			;6fd6
	ld a,(0e057h)		;6fd7   ; 0xE057: columna de la bola
	ld b,(ix+000h)		;6fda
	add a,b			;6fdd   ; la columna
	ld (0e057h),a		;6fde   ; 0xE057: columna de la bola
	ld a,(0e056h)		;6fe1   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ld b,(iy+000h)		;6fe4
	add a,b			;6fe7   ; y la fila
	ld (0e056h),a		;6fe8   ; 0xE056: fila de la bola (y la columna en 0xE057)
	call pinta_bola		;6feb
	ld a,(0e062h)		;6fee   ; 0xE062: la velocidad del viento; en el green, los pasos que lleva frenando la bola
	inc a			;6ff1   ; la espera de este paso
	ld b,a			;6ff2
	ld a,(0e07bh)		;6ff3   ; 0xE07B: contador de uso general: matas del borde, pasos hasta salir del agua, sumas de la tarjeta, bola en el agujero
	and a			;6ff6
	jr z,putt_espera		;6ff7   ; no esta en el agujero
	ld b,004h		;6ff9   ; en el agujero, mas rapido
putt_espera:		; Y mira si pisa el agujero
	call espera		;6ffb
	call pisa_agujero		;6ffe
	ld a,c			;7001
	and a			;7002
	jr z,putt_fuera		;7003   ; no
	ld (0e07bh),a		;7005   ; 0xE07B: contador de uso general: matas del borde, pasos hasta salir del agua, sumas de la tarjeta, bola en el agujero
	pop bc			;7008
	ld a,b			;7009   ; pisar el agujero gasta un paso de mas
	and a			;700a
	sub 001h		;700b
	jr z,putt_ultimo		;700d
	jr c,putt_ultimo		;700f
	jr putt_pisa		;7011
putt_ultimo:		; Le queda uno
	ld a,001h		;7013
putt_pisa:		; Sigue
	ld b,a			;7015
	push bc			;7016
	jr putt_sigue		;7017
putt_fuera:		; Ha salido del agujero o no lo ha tocado
	ld a,(0e07bh)		;7019   ; 0xE07B: contador de uso general: matas del borde, pasos hasta salir del agua, sumas de la tarjeta, bola en el agujero
	and a			;701c
	jr z,putt_sigue		;701d   ; no lo ha tocado
	call roza_agujero		;701f   ; lo ha rozado: gira
	pop bc			;7022
	push bc			;7023
	ld a,(0e091h)		;7024   ; 0xE091: aviso entre rutinas: con boton 2 se vuelve atras; en el agua, ya ha botado; en el green, puede saltar
	and a			;7027
	jr z,putt_roza		;7028   ; ya ha saltado
	ld a,b			;702a
	cp 00fh		;702b   ; con 15 pasos o mas por delante, salta
	call nc,salta_agujero		;702d
putt_roza:		; Ya esta fuera
	xor a			;7030
	ld (0e07bh),a		;7031   ; 0xE07B: contador de uso general: matas del borde, pasos hasta salir del agua, sumas de la tarjeta, bola en el agujero
putt_sigue:		; El paso siguiente
	inc ix		;7034
	inc iy		;7036
	call pisa_cuesta		;7038   ; las cuestas
	pop bc			;703b
	call putt_borde		;703c   ; los bordes
	ld hl,0e01fh		;703f   ; 0xE01F: contador: los puntos del contorno, o los pasos hasta el siguiente frenazo en el green
	dec (hl)			;7042
	jr nz,putt_otro		;7043   ; aun no toca frenar
	ld a,008h		;7045
	ld (0e01fh),a		;7047   ; 0xE01F: contador: los puntos del contorno, o los pasos hasta el siguiente frenazo en el green
	ld a,(0e062h)		;704a   ; 0xE062: la velocidad del viento; en el green, los pasos que lleva frenando la bola
	inc a			;704d
	cp 00ah		;704e   ; 10 no se usa
	jr nz,putt_frena		;7050
	dec a			;7052   ; se queda en 9
putt_frena:		; Mas espera
	ld (0e062h),a		;7053   ; 0xE062: la velocidad del viento; en el green, los pasos que lleva frenando la bola
putt_otro:		; Quedan pasos
	dec b			;7056
	jp nz,putt_paso		;7057
	call pisa_agujero		;705a   ; se ha parado
	ld a,c			;705d
	and a			;705e
	jp z,putt		;705f   ; no esta en el agujero: otro golpe
	ld a,00fh		;7062   ; dentro
	ld (0e055h),a		;7064   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	jp bola_dentro		;7067
putt_borde:		; En el borde de la pantalla la bola se para, menos en el izquierdo
	ld hl,0e057h		;706a   ; 0xE057: columna de la bola
	ld a,(hl)			;706d
	cp 008h		;706e   ; por la izquierda
	jr nc,putt_borde_derecha		;7070
	inc (hl)			;7072   ; una columna adentro, y sigue: aqui falta el salto que tienen los otros tres bordes
putt_borde_derecha:		; Por la derecha
	cp 0deh		;7073
	jr c,putt_borde_arriba		;7075
	dec (hl)			;7077
	jr putt_borde_para		;7078
putt_borde_arriba:		; Por arriba
	dec hl			;707a
	ld a,(hl)			;707b
	cp 028h		;707c
	jr nc,putt_borde_abajo		;707e
	inc (hl)			;7080   ; una fila adentro
	jr putt_borde_para		;7081
putt_borde_abajo:		; Por abajo
	cp 0b3h		;7083
	ret c			;7085   ; esta dentro
putt_borde_para:		; Fuera del bucle, y otro golpe
	pop af			;7086
	jp putt		;7087
salta_agujero:		; Va demasiado fuerte: la bola salta por encima del agujero
	ld a,004h		;708a
	call suena		;708c   ; suena
	ld a,004h		;708f   ; un tamano mayor
	call salta_sube		;7091
	ld b,009h		;7094   ; sube
	call espera		;7096
	ld a,008h		;7099   ; y otro
	call salta_sube		;709b
	ld b,00fh		;709e
	call espera		;70a0
	ld a,004h		;70a3   ; baja
	call salta_baja		;70a5
	ld b,00fh		;70a8   ; y al suelo
	call espera		;70aa
	xor a			;70ad
	call salta_baja		;70ae
	ld (0e091h),a		;70b1   ; 0xE091: aviso entre rutinas: con boton 2 se vuelve atras; en el agua, ya ha botado; en el green, puede saltar
	ret			;70b4
salta_sube:		; Tres filas mas arriba
	ld (0e058h),a		;70b5   ; 0xE058: dibujo de la bola: el tamano segun la altura
	ld hl,0e056h		;70b8   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ld a,(hl)			;70bb
	sub 003h		;70bc
	ld (hl),a			;70be
salta_pinta:		; Se ve
	call pinta_bola		;70bf
	ret			;70c2
salta_baja:		; Tres filas mas abajo
	ld (0e058h),a		;70c3   ; 0xE058: dibujo de la bola: el tamano segun la altura
	ld hl,0e056h		;70c6   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ld a,(hl)			;70c9
	add a,003h		;70ca
	ld (hl),a			;70cc
	jr salta_pinta		;70cd
pisa_agujero:		; C: cuantos de los dos puntos del centro de la bola estan en negro
	ld hl,(0e056h)		;70cf   ; 0xE056: fila de la bola (y la columna en 0xE057)
	push hl			;70d2
	ld c,000h		;70d3
	ld hl,0e056h		;70d5   ; 0xE056: fila de la bola (y la columna en 0xE057)
	inc (hl)			;70d8   ; una fila mas abajo
	call mira_suelo		;70d9
	ld a,(0e06ah)		;70dc   ; 0xE06A: donde esta la bola: 1 bunker, 2 agua, 3 calle, 4 rough, 5 tronco, 6 copa, 7 salida o green, 8 negro
	cp 008h		;70df   ; negro
	jr nz,pisa_agujero_2		;70e1
	inc c			;70e3
pisa_agujero_2:		; Y una columna a la derecha
	ld hl,0e057h		;70e4   ; 0xE057: columna de la bola
	inc (hl)			;70e7
	call mira_suelo		;70e8
	ld a,(0e06ah)		;70eb   ; 0xE06A: donde esta la bola: 1 bunker, 2 agua, 3 calle, 4 rough, 5 tronco, 6 copa, 7 salida o green, 8 negro
	cp 008h		;70ee   ; negro
	jr nz,pisa_agujero_fin		;70f0
	inc c			;70f2
pisa_agujero_fin:		; La bola, como estaba
	pop hl			;70f3
	ld (0e056h),hl		;70f4   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ret			;70f7
da_por_buena:		; En match play se puede dar por metida la bola del contrario: HIS BALL IS OK ?
	ld hl,0e09fh		;70f8   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	bit 7,(hl)		;70fb
	ret z			;70fd   ; no es match play
	push hl			;70fe
	ld hl,054b6h		;70ff   ; la interrogacion, al caracter 0x27
	ld de,02138h		;7102
	ld bc,00008h		;7105   ; ocho bytes
	call 0005ch		;7108   ; BIOS LDIRVM - Block transfers to VRAM from memory
	pop hl			;710b
	ld a,(hl)			;710c
	and 030h		;710d   ; alguno ha acabado
	jr z,da_por_buena_ninguno		;710f   ; ninguno
	ld a,(0e071h)		;7111   ; 0xE071: golpes de este hoyo del jugador que tira
	ld hl,0e09eh		;7114   ; 0xE09E: golpes del otro jugador
	cp (hl)			;7117   ; el que falta, con un golpe menos que el otro
	ret c			;7118   ; si aun puede ganar, no se pregunta
	call cambia_mando		;7119   ; contesta el contrario
	call pinta_pregunta		;711c   ; la pregunta
	call pregunta		;711f
	and a			;7122
	jr nz,da_por_buena_si		;7123   ; un boton: que si
	call cambia_mando		;7125   ; no: sigue tirando
	ret			;7128
da_por_buena_si:		; Se acaba el hoyo con ese golpe
	pop af			;7129
	call cambia_mando		;712a
	jp apunta_golpes		;712d
da_por_buena_ninguno:		; No ha acabado ninguno: se pregunta al que va a tirar por la bola del otro
	ld a,(0e071h)		;7130   ; 0xE071: golpes de este hoyo del jugador que tira
	ld hl,0e09eh		;7133   ; 0xE09E: golpes del otro jugador
	cp (hl)			;7136
	jr z,da_por_buena_cerca		;7137   ; los mismos golpes
	ret nc			;7139   ; lleva mas
da_por_buena_cerca:		; Solo si la del otro esta a menos de 40 puntos
	ld a,(0e0a4h)		;713a   ; 0xE0A4: distancia al hoyo del otro
	cp 028h		;713d
	ret nc			;713f
	call pinta_pregunta		;7140
	call pregunta		;7143
	and a			;7146
	ret z			;7147   ; que no
	ld hl,0e071h		;7148   ; 0xE071: golpes de este hoyo del jugador que tira
	dec (hl)			;714b   ; este golpe no lo da
	ld hl,0e09eh		;714c   ; 0xE09E: golpes del otro jugador
	inc (hl)			;714f   ; y al otro se le cuenta uno
	call cambia_datos		;7150
	ld a,0bfh		;7153   ; la bola del otro, quitada
	ld (0e056h),a		;7155   ; 0xE056: fila de la bola (y la columna en 0xE057)
	pop af			;7158
	call cambia_mando		;7159
	call pinta_golpes		;715c   ; sus golpes
	jp apunta_golpes		;715f
pregunta:		; Un boton es que si (A distinto de 0); una direccion, que no
	ld a,001h		;7162
	ld (0e0adh),a		;7164   ; 0xE0AD: parpadeo del rotulo del jugador: bit 0 encendido, bit 1 borrado
	ld de,00200h		;7167
	ld (0e0aeh),de		;716a   ; 0xE0AE: cuenta del parpadeo
	ld (0e0b0h),de		;716e   ; 0xE0B0: periodo del parpadeo
pregunta_espera:		; Hasta que se conteste
	call lee_mandos		;7172
	ld a,(0e008h)		;7175   ; 0xE008: botones: bit 0 el 1 (espacio, Z, A), bit 1 el 2 (X, B)
	and a			;7178
	jr nz,pregunta_fin		;7179
	ld a,(0e007h)		;717b   ; 0xE007: direccion pedida: 0 derecha, 2 arriba, 4 izquierda, 6 abajo, impares en diagonal, 8 ninguna
	cp 008h		;717e
	jr z,pregunta_espera		;7180   ; nada
	xor a			;7182   ; no
pregunta_fin:		; Sin parpadeo
	push af			;7183
	xor a			;7184
	ld (0e0adh),a		;7185   ; 0xE0AD: parpadeo del rotulo del jugador: bit 0 encendido, bit 1 borrado
	call pinta_rotulos		;7188
	pop af			;718b
	ret			;718c
cambia_mando:		; Pasa el mando al otro jugador
	ld a,(0e09fh)		;718d   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	xor 002h		;7190
	ld (0e09fh),a		;7192   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	ret			;7195
pinta_pregunta:		; HIS BALL IS OK ?
	ld hl,0719dh		;7196
	call pinta_mensaje		;7199
	ret			;719c

; ----------------------------------------------------------------------
; DATOS texto_bola_buena: "HIS BALL IS OK ?"
;   0x719d..0x71ae  (17 bytes)
DATA_texto_bola_buena:
	defb 011h,012h,01ch,024h,00bh,00ah,015h,015h,024h,012h,01ch,024h,018h,014h,024h,027h	; 719d  ...$....$..$..$'
	defb 024h	; 71ad

; ======================================================================
; CODIGO 0x71ae..0x728a  (220 bytes)
; ======================================================================


bola_dentro:		; La bola, dentro: suena, se quita y se apuntan los golpes
	ld a,(0e0a2h)		;71ae   ; 0xE0A2: los golpes que se permiten: el par mas 7
	ld hl,0e071h		;71b1   ; 0xE071: golpes de este hoyo del jugador que tira
	cp (hl)			;71b4
	jr c,dentro_quita		;71b5   ; se han acabado los golpes: no suena
	ld a,005h		;71b7   ; el quinto sonido
	call suena		;71b9
dentro_quita:		; Sin bola ni sombra
	ld a,0bfh		;71bc
	ld (0e056h),a		;71be   ; 0xE056: fila de la bola (y la columna en 0xE057)
	xor a			;71c1
	ld (0ee0fh),a		;71c2   ; 0xEE0F: color de la sombra
	call pinta_bola		;71c5
	ld b,0ffh		;71c8   ; casi dos segundos
	call espera		;71ca
apunta_golpes:		; El resultado y la tarjeta
	call apunta_acabado		;71cd
	call resultado		;71d0
	ld hl,0e09fh		;71d3   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	ld a,(0e071h)		;71d6   ; 0xE071: golpes de este hoyo del jugador que tira
	ld ix,(0e097h)		;71d9   ; la casilla de este hoyo
	bit 1,(hl)		;71dd   ; el jugador 2
	jr nz,apunta_golpes_2		;71df
	ld (ix+000h),a		;71e1   ; en la del 1
	jr apunta_golpes_fin		;71e4
apunta_golpes_2:		; En la del 2
	ld (ix+012h),a		;71e6
apunta_golpes_fin:		; En el green, hasta que acaben los dos
	ld a,(0e055h)		;71e9   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	cp 00fh		;71ec
	ret nz			;71ee   ; en el campo, sigue quien llamo
	ld a,(0e09fh)		;71ef   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	and 030h		;71f2
	cp 030h		;71f4
	jp nz,putt		;71f6   ; falta el otro
	ld b,078h		;71f9
	call espera		;71fb
	ret			;71fe
agujero_grande:		; El agujero del green: ocho puntos por cada uno de los que lo separan del centro
	ld a,(0e06ch)		;71ff   ; 0xE06C: columna del hoyo
	ld hl,0e07dh		;7202   ; 0xE07D: centro del green: columna
	sub (hl)			;7205
	jr nc,agujero_derecha		;7206   ; a la derecha
	neg		;7208
	sla a		;720a   ; por ocho, hacia la izquierda
	sla a		;720c
	sla a		;720e
	neg		;7210
	jr agujero_columna		;7212
agujero_derecha:		; Por ocho
	sla a		;7214
	sla a		;7216
	sla a		;7218
agujero_columna:		; Desde la columna 0x70
	add a,070h		;721a
	ld (0e003h),a		;721c   ; 0xE003: columna del punto
	ld a,(0e06bh)		;721f   ; 0xE06B: el hoyo: fila (y la columna en 0xE06C)
	ld hl,0e07ch		;7222   ; 0xE07C: centro del green: fila
	sub (hl)			;7225
	jr nc,agujero_abajo		;7226   ; por debajo
	neg		;7228
	sla a		;722a   ; por ocho, hacia arriba
	sla a		;722c
	sla a		;722e
	neg		;7230
	jr agujero_fila		;7232
agujero_abajo:		; Por ocho
	sla a		;7234
	sla a		;7236
	sla a		;7238
agujero_fila:		; Desde la fila 0x6A
	add a,06ah		;723a
	ld (0e002h),a		;723c   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	ld hl,(0e002h)		;723f   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	ld a,0fch		;7242   ; cuatro filas menos
	add a,l			;7244
	ld l,a			;7245
	ld (0e06bh),hl		;7246   ; 0xE06B: el hoyo: fila (y la columna en 0xE06C)
	ld ix,0728ah		;7249   ; su dibujo
	ld hl,(0e002h)		;724d   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	ld (0e07ch),hl		;7250   ; el centro, para rozarlo
	ld hl,0e07ch		;7253   ; 0xE07C: centro del green: fila
	ld a,(hl)			;7256
	sub 009h		;7257   ; menos nueve: asi se compara con la fila de la bola
	ld (hl),a			;7259
	ld b,006h		;725a   ; seis filas
agujero_linea:		; Dos caracteres
	push bc			;725c
	ld b,002h		;725d
agujero_byte:		; Un byte y su color
	push bc			;725f
	call sitio_vram		;7260
	ld a,(ix+000h)		;7263
	call 0004dh		;7266   ; BIOS WRTVRM - Writes data in VRAM
	ld de,02000h		;7269   ; los colores, 0x2000 por debajo
	and a			;726c
	sbc hl,de		;726d
	ld a,012h		;726f   ; negro y verde medio
	call 0004dh		;7271   ; BIOS WRTVRM - Writes data in VRAM
	ld hl,0e003h		;7274   ; 0xE003: columna del punto
	ld a,(hl)			;7277
	add a,008h		;7278
	ld (hl),a			;727a
	inc ix		;727b   ; el siguiente
	pop bc			;727d
	djnz agujero_byte		;727e
	ld a,(hl)			;7280
	sub 010h		;7281   ; vuelve a la izquierda
	ld (hl),a			;7283
	dec hl			;7284
	inc (hl)			;7285   ; una fila mas
	pop bc			;7286
	djnz agujero_linea		;7287
	ret			;7289

; ----------------------------------------------------------------------
; DATOS dibujo_agujero: El agujero en el green, 16 puntos de ancho y 6 de alto
;   0x728a..0x7296  (12 bytes)
DATA_dibujo_agujero:
	defb 003h,0c0h	; 728a
	defb 00fh,0f0h	; 728c
	defb 01fh,0f8h	; 728e
	defb 01fh,0f8h	; 7290
	defb 00fh,0f0h	; 7292
	defb 003h,0c0h	; 7294

; ======================================================================
; CODIGO 0x7296..0x72be  (40 bytes)
; ======================================================================


limpia_green:		; Vacia de golpe los caracteres del centro del green, para que el relleno tarde menos
	ld hl,05840h		;7296   ; fila 64, columna 88
	ld (0e002h),hl		;7299   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	ld ix,l72bdh		;729c
	call sitio_vram		;72a0
	xor a			;72a3
	ld b,00eh		;72a4   ; 14 filas de caracteres
limpia_fila:		; Una
	push bc			;72a6
	ld b,(ix+001h)		;72a7   ; cuantos bytes
	inc ix		;72aa
	inc ix		;72ac
limpia_byte:		; A cero
	call 0004dh		;72ae   ; BIOS WRTVRM - Writes data in VRAM
	inc hl			;72b1
	djnz limpia_byte		;72b2
	ld d,000h		;72b4   ; lo que hay hasta la fila siguiente
	ld e,(ix+000h)		;72b6
	add hl,de			;72b9
	pop bc			;72ba
	djnz limpia_fila		;72bb
L_72BD:
	ret			;72bd

; ----------------------------------------------------------------------
; DATOS hueco_green: Cuantos bytes se limpian y cuantos se saltan en las 14
;   filas de caracteres del green
;   0x72be..0x72d9  (27 bytes)
DATA_hueco_green:
	defb 040h,0a8h	; 72be
	defb 070h,088h	; 72c0
	defb 080h,078h	; 72c2
	defb 090h,068h	; 72c4
	defb 0a0h,060h	; 72c6
	defb 0a0h,058h	; 72c8
	defb 0b0h,050h	; 72ca
	defb 0b0h,058h	; 72cc
	defb 0a0h,060h	; 72ce
	defb 0a0h,068h	; 72d0
	defb 090h,078h	; 72d2
	defb 080h,088h	; 72d4
	defb 070h,0a8h	; 72d6
	defb 040h	; 72d8

; ======================================================================
; CODIGO 0x72d9..0x743a  (353 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== RESULTADOS =====
; ----------------------------------------------------------------------
mensaje_resultado:		; El mensaje segun los golpes y el par (en B)
	ld a,(0e071h)		;72d9   ; 0xE071: golpes de este hoyo del jugador que tira
	push af			;72dc
	cp 001h		;72dd   ; un solo golpe
	jr nz,resultado_cuenta		;72df
	call hoyo_en_uno		;72e1   ; HOLE IN ONE
	pop af			;72e4
	ret			;72e5
resultado_cuenta:		; Golpes menos par, mas 4: 1 es ALBATROSS y 4 es PAR
	pop af			;72e6
	sub b			;72e7
	add a,004h		;72e8
	jp m,resultado_nada		;72ea   ; menos que eso no hay
	ld hl,0742eh		;72ed   ; 17 bytes antes del primero
	cp 008h		;72f0
	jr c,resultado_busca		;72f2   ; hasta TRIPLE BOGEY
	ld a,008h		;72f4   ; y de ahi en adelante, FIGHT
resultado_busca:		; 17 letras por mensaje
	ld b,a			;72f6
	ld de,00011h		;72f7
resultado_suma:		; El suyo
	add hl,de			;72fa
	djnz resultado_suma		;72fb
mensaje_parpadea:		; Sale tres veces
	ld b,002h		;72fd
parpadea_una:		; Puesto y quitado
	push bc			;72ff
	push hl			;7300
	call pinta_mensaje		;7301
	ld b,03ch		;7304   ; medio segundo
	call espera		;7306
	call borra_mensaje		;7309
	ld b,03ch		;730c   ; medio segundo
	call espera		;730e
	pop hl			;7311
	pop bc			;7312
	djnz parpadea_una		;7313
	call pinta_mensaje		;7315   ; la tercera se queda
	ld b,03ch		;7318
	call espera		;731a
resultado_nada:		; Sin mensaje
	ret			;731d
resultado_match:		; En match play: el mensaje, y el hoyo para el que haga menos
	ld hl,0e071h		;731e   ; 0xE071: golpes de este hoyo del jugador que tira
	call ya_perdido		;7321
	jr c,resultado_match_gana		;7324   ; lo ha perdido sin acabar
	ld a,(0e07eh)		;7326   ; 0xE07E: el par del hoyo
	ld b,a			;7329
	call mensaje_resultado		;732a   ; el mensaje
resultado_match_gana:		; Cuando acaban los dos
	ld hl,0e09fh		;732d   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	ld a,(hl)			;7330
	and 030h		;7331
	cp 030h		;7333
	ret nz			;7335   ; falta uno
	ld a,(0e09eh)		;7336   ; 0xE09E: golpes del otro jugador
	ld b,a			;7339
	ld a,(0e071h)		;733a   ; 0xE071: golpes de este hoyo del jugador que tira
	cp b			;733d
	jr z,resultado_match_fin		;733e   ; empate
	jr c,resultado_match_suma		;7340   ; el que tira ha hecho menos
	ld hl,0e09dh		;7342   ; un hoyo mas para el otro
	inc (hl)			;7345
	jr resultado_match_fin		;7346
resultado_match_suma:		; Un hoyo mas para el que tira
	ld hl,0e074h		;7348   ; 0xE074: resultado del jugador que tira: golpes sobre el par, o hoyos ganados
	inc (hl)			;734b
resultado_match_fin:		; Ya
	ret			;734c
pinta_ventaja:		; La ventaja en el panel, contada desde el 1
	ld hl,0e09fh		;734d   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	bit 1,(hl)		;7350   ; el jugador 2
	jr nz,ventaja_2		;7352
	call ventaja		;7354
	ret			;7357
ventaja_2:		; Se cambian los datos y se vuelven a cambiar
	call cambia_datos		;7358
	call ventaja		;735b
	call cambia_datos		;735e
	ret			;7361
ventaja:		; La cifra en el lado del que gana, o EVEN
	ld hl,03c33h		;7362
	ld bc,00006h		;7365   ; los resultados, en blanco
	ld a,024h		;7368
	call 00056h		;736a   ; BIOS FILVRM - Fills VRAM with value
	ld a,(0e074h)		;736d   ; 0xE074: resultado del jugador que tira: golpes sobre el par, o hoyos ganados
	ld hl,0e09dh		;7370   ; 0xE09D: resultado del otro jugador
	sub (hl)			;7373
	jr z,ventaja_even		;7374   ; iguales
	jr nc,ventaja_1		;7376   ; gana el 1
	ld hl,03c38h		;7378   ; el lado del 2
	neg		;737b   ; en positivo
	jr ventaja_pinta		;737d
ventaja_1:		; El lado del 1
	ld hl,03c33h		;737f
ventaja_pinta:		; La cifra
	call 0004dh		;7382   ; BIOS WRTVRM - Writes data in VRAM
	ld (0e0a5h),a		;7385   ; 0xE0A5: la ventaja en match play, sin signo
	cp 00ah		;7388   ; diez
	call z,ventaja_diez		;738a
	ret			;738d
ventaja_even:		; EVEN
	ld (0e0a5h),a		;738e   ; 0xE0A5: la ventaja en match play, sin signo
	ld hl,03c34h		;7391
	ld ix,0743ah		;7394
	call pinta_texto		;7398
	ret			;739b
ventaja_diez:		; Un 10 con dos cifras
	xor a			;739c
	call 0004dh		;739d   ; BIOS WRTVRM - Writes data in VRAM
	dec hl			;73a0
	inc a			;73a1   ; el 1 delante
	call 0004dh		;73a2   ; BIOS WRTVRM - Writes data in VRAM
	ret			;73a5
resultado:		; Suma los golpes sobre el par y los pinta; en match play, el hoyo
	ld a,(0e0a2h)		;73a6   ; 0xE0A2: los golpes que se permiten: el par mas 7
	ld hl,0e071h		;73a9   ; 0xE071: golpes de este hoyo del jugador que tira
	cp (hl)			;73ac
	jr nc,resultado_modo		;73ad   ; no se ha pasado
	ld (0e071h),a		;73af   ; 0xE071: golpes de este hoyo del jugador que tira
	call demasiados_golpes		;73b2   ; OVER TIMES
resultado_modo:		; Match play aparte
	ld hl,0e09fh		;73b5   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	bit 7,(hl)		;73b8
	jp nz,resultado_match		;73ba
	ld a,(0e07eh)		;73bd   ; 0xE07E: el par del hoyo
	ld b,a			;73c0
	ld a,(0e074h)		;73c1   ; 0xE074: resultado del jugador que tira: golpes sobre el par, o hoyos ganados
	ld c,a			;73c4
	ld a,(0e071h)		;73c5   ; 0xE071: golpes de este hoyo del jugador que tira
	add a,c			;73c8   ; el resultado mas los golpes de este hoyo
	sub b			;73c9   ; menos el par
	ld (0e074h),a		;73ca   ; 0xE074: resultado del jugador que tira: golpes sobre el par, o hoyos ganados
	call mensaje_resultado		;73cd   ; el mensaje
	ld hl,03c31h		;73d0
	call mitad_del_que_tira		;73d3   ; en la mitad del que tira
	ld a,024h		;73d6
	call 0004dh		;73d8   ; BIOS WRTVRM - Writes data in VRAM
	ld a,(0e074h)		;73db   ; 0xE074: resultado del jugador que tira: golpes sobre el par, o hoyos ganados
	push af			;73de
	and a			;73df
	jr z,resultado_even		;73e0   ; en el par justo
	jp m,resultado_menos		;73e2   ; por debajo
	ld c,02bh		;73e5   ; el "+"
	jr resultado_cifras		;73e7
resultado_menos:		; El "-"
	ld c,02dh		;73e9
	pop af			;73eb
	neg		;73ec   ; en positivo
	push af			;73ee
resultado_cifras:		; Las cifras, de derecha a izquierda
	pop af			;73ef
	ld de,0e800h		;73f0   ; aqui se guardan
	ld h,000h		;73f3
	ld l,a			;73f5
resultado_cifra:		; Entre diez
	ld a,00ah		;73f6
	call divide		;73f8
	ld (de),a			;73fb
	inc de			;73fc
	ld a,l			;73fd
	and a			;73fe
	jr nz,resultado_cifra		;73ff   ; quedan mas
	dec a			;7401   ; 0xFF: el final
	ld (de),a			;7402
	push bc			;7403
	ld hl,03c33h		;7404   ; la casilla de las unidades
	call mitad_del_que_tira		;7407
	pop bc			;740a
	ld de,0e800h		;740b   ; 0xE800: las alturas de cada paso (0xFF quieta, 0xFE hacia atras)
	ld b,005h		;740e   ; cinco casillas
resultado_pinta:		; Una cifra
	ld a,(de)			;7410
	cp 0ffh		;7411
	jr z,resultado_signo		;7413   ; no hay mas
	call 0004dh		;7415   ; BIOS WRTVRM - Writes data in VRAM
	inc de			;7418
	dec hl			;7419
	djnz resultado_pinta		;741a
resultado_signo:		; El signo delante
	ld a,c			;741c
resultado_relleno:		; Y espacios hasta el principio
	call 0004dh		;741d   ; BIOS WRTVRM - Writes data in VRAM
	ld a,024h		;7420
	dec hl			;7422
	djnz resultado_relleno		;7423
	ret			;7425
resultado_even:		; EVEN
	ld hl,03c30h		;7426
	call mitad_del_que_tira		;7429
	ld de,0743ah		;742c
	ld b,004h		;742f   ; cuatro letras
resultado_even_letra:		; Una
	ld a,(de)			;7431
	call 0004dh		;7432   ; BIOS WRTVRM - Writes data in VRAM
	inc hl			;7435
	inc de			;7436
	djnz resultado_even_letra		;7437
	ret			;7439

; ----------------------------------------------------------------------
; DATOS texto_even: "EVEN"
;   0x743a..0x743f  (5 bytes)
DATA_texto_even:
	defb 00eh,01fh,00eh,017h,07ah	; 743a

; ----------------------------------------------------------------------
; DATOS textos_resultado: "NICE ALBATROSS", "NICE EAGLE", "NICE BIRDIE", "NICE
;   PAR", "BOGEY", "DOUBLE BOGEY", "TRIPLE BOGEY" y "FIGHT", 17 caracteres
;   cada uno
;   0x743f..0x74c7  (136 bytes)
DATA_textos_resultado:
	defb 017h,012h,00ch,00eh,024h,03ah,045h,03bh,03ah,04dh,04bh,048h,04ch,04ch,024h,024h,024h	; 743f  ....$:E;:MKHLL$$$
	defb 017h,012h,00ch,00eh,024h,03eh,03ah,040h,045h,03eh,024h,024h,024h,024h,024h,024h,024h	; 7450  ....$>:@E>$$$$$$$
	defb 017h,012h,00ch,00eh,024h,03bh,042h,04bh,03dh,042h,03eh,024h,024h,024h,024h,024h,024h	; 7461  ....$;BK=B>$$$$$$
	defb 017h,012h,00ch,00eh,024h,019h,00ah,01bh,024h,024h,024h,024h,024h,024h,024h,024h,024h	; 7472  ....$...$$$$$$$$$
	defb 00bh,018h,010h,00eh,022h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h	; 7483  ...."$$$$$$$$$$$$
	defb 00dh,018h,01eh,00bh,015h,00eh,024h,00bh,018h,010h,00eh,022h,024h,024h,024h,024h,024h	; 7494  ......$...."$$$$$
	defb 01dh,01bh,012h,019h,015h,00eh,024h,00bh,018h,010h,00eh,022h,024h,024h,024h,024h,024h	; 74a5  ......$...."$$$$$
	defb 00fh,012h,010h,011h,01dh,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h	; 74b6  .....$$$$$$$$$$$$

; ======================================================================
; CODIGO 0x74c7..0x74f7  (48 bytes)
; ======================================================================


pinta_golpes:		; Los golpes de este hoyo en el panel
	ld a,(0e071h)		;74c7   ; 0xE071: golpes de este hoyo del jugador que tira
	ld h,000h		;74ca
	ld l,a			;74cc
	ld a,00ah		;74cd   ; entre diez
	call divide		;74cf
	ld b,l			;74d2   ; las decenas
	ld hl,03c53h		;74d3
	call mitad_del_que_tira		;74d6   ; en la mitad del que tira
	call 0004dh		;74d9   ; BIOS WRTVRM - Writes data in VRAM | las unidades
	ld a,b			;74dc
	and a			;74dd
	jr nz,golpes_decenas		;74de   ; hay decenas
	ld a,024h		;74e0   ; un espacio
golpes_decenas:		; Delante
	dec hl			;74e2
	call 0004dh		;74e3   ; BIOS WRTVRM - Writes data in VRAM
	ret			;74e6
mitad_del_que_tira:		; Con dos jugadores y tirando el 2, HL cinco mas alla
	push af			;74e7
	ld a,(0e09fh)		;74e8   ; 0xE09F: estado: 0 honor, 1 quien tira, 2 y 3 en el green, 4 y 5 han acabado, 6 dos jugadores, 7 match play
	and 042h		;74eb   ; dos jugadores, y tira el 2
	cp 042h		;74ed
	jr nz,mitad_fin		;74ef
	ld de,00005h		;74f1   ; cinco casillas
	add hl,de			;74f4
mitad_fin:		; HL queda listo
	pop af			;74f5
	ret			;74f6

; ----------------------------------------------------------------------
; DATOS texto_demasiados: "OVER TIMES"
;   0x74f7..0x7508  (17 bytes)
DATA_texto_demasiados:
	defb 018h,01fh,00eh,01bh,024h,01dh,012h,016h,00eh,01ch,024h,024h,024h,024h,024h,024h	; 74f7  ....$.....$$$$$$
	defb 024h	; 7507

; ======================================================================
; CODIGO 0x7508..0x7622  (282 bytes)
; ======================================================================


demasiados_golpes:		; Se queda en los permitidos y sale OVER TIMES
	ld (0e071h),a		;7508   ; 0xE071: golpes de este hoyo del jugador que tira
	ld hl,074f7h		;750b
	call mensaje_parpadea		;750e
	ret			;7511

; ----------------------------------------------------------------------
; ===== LAS CUESTAS =====
; ----------------------------------------------------------------------
borra_cuestas:		; El mapa de cuestas, vacio
	ld hl,0ea00h		;7512   ; 0xEA00: mapa de cuestas del green, 32 por fila
	ld de,0ea01h		;7515   ; 32 columnas por 24 filas
	ld bc,00300h		;7518
	xor a			;751b
	ld (hl),a			;751c   ; a cero
	ldir		;751d
	ret			;751f
marca_cuesta:		; La cuesta en el mapa: cuatro casillas, seis, seis y cuatro
	ld a,(0e002h)		;7520   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	srl a		;7523   ; la fila entre ocho
	srl a		;7525
	srl a		;7527
	and 01fh		;7529
	ld b,a			;752b
	ld hl,0ea00h		;752c   ; el mapa
	ld de,00020h		;752f   ; 32 casillas por fila
marca_fila:		; Su fila
	add hl,de			;7532
	djnz marca_fila		;7533
	ld a,(0e003h)		;7535   ; 0xE003: columna del punto
	srl a		;7538   ; la columna entre ocho
	srl a		;753a
	srl a		;753c
	and 01fh		;753e
	ld d,000h		;7540
	ld e,a			;7542
	add hl,de			;7543
	ld b,004h		;7544   ; cuatro casillas
	ld a,(ix+000h)		;7546
	call marca_casillas		;7549
	ld de,0001bh		;754c   ; la fila siguiente, una casilla antes
	add hl,de			;754f
	ld b,006h		;7550   ; seis
	call marca_casillas		;7552
	dec de			;7555
	add hl,de			;7556
	ld b,006h		;7557   ; otras seis
	call marca_casillas		;7559
	inc de			;755c
	add hl,de			;755d
	ld b,004h		;755e   ; y cuatro
	call marca_casillas		;7560
	ret			;7563
marca_casillas:		; B casillas con el tipo de la cuesta
	ld (hl),a			;7564
	inc hl			;7565
	djnz marca_casillas		;7566
	ret			;7568
pinta_cuestas:		; Las cuestas de este hoyo: al mapa y a la pantalla
	call borra_cuestas		;7569
	ld ix,(0e07fh)		;756c   ; 0xE07F: puntero a los datos de los hoyos en la ROM
cuesta:		; Una
	ld a,(ix+000h)		;7570
	cp 0ffh		;7573   ; el final
	jr nz,cuesta_dibujo		;7575
	inc ix		;7577   ; salta el 0xFF y el 0xFE
	inc ix		;7579   ; queda en el hoyo siguiente
	ld (0e07fh),ix		;757b   ; 0xE07F: puntero a los datos de los hoyos en la ROM
	ret			;757f
cuesta_dibujo:		; Su flecha
	ld hl,l761ah		;7580
	ld de,00008h		;7583   ; ocho bytes cada una, desde 0x7622
	ld b,a			;7586
cuesta_busca:		; La suya
	add hl,de			;7587
	djnz cuesta_busca		;7588
	push hl			;758a
	pop iy		;758b
	ld a,(ix+001h)		;758d
	push af			;7590
	and 00fh		;7591   ; la fila: los cuatro bits bajos
	add a,008h		;7593   ; desde la fila 8 de caracteres
	sla a		;7595   ; por ocho
	sla a		;7597
	sla a		;7599
	ld (0e002h),a		;759b   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	pop af			;759e
	sra a		;759f   ; la columna: los cuatro altos
	sra a		;75a1
	sra a		;75a3
	sra a		;75a5
	and 00fh		;75a7
	add a,005h		;75a9   ; desde la columna 5
	sla a		;75ab   ; por ocho
	sla a		;75ad
	sla a		;75af
	and 0f8h		;75b1
	ld (0e003h),a		;75b3   ; 0xE003: columna del punto
	call marca_cuesta		;75b6   ; al mapa
	inc ix		;75b9   ; dos bytes por cuesta
	inc ix		;75bb
	ld b,002h		;75bd   ; la primera y la cuarta fila
cuesta_filas_4:		; Cuatro flechas
	push bc			;75bf
	call sitio_vram		;75c0
	ld b,004h		;75c3   ; cuatro
cuesta_flecha_4:		; Una
	push iy		;75c5
	push bc			;75c7
	ld b,008h		;75c8   ; ocho bytes
cuesta_byte_4:		; Uno
	call cuesta_pinta_byte		;75ca
	djnz cuesta_byte_4		;75cd
	pop bc			;75cf
	pop iy		;75d0
	djnz cuesta_flecha_4		;75d2
	ld hl,0e002h		;75d4   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	ld a,(hl)			;75d7
	add a,018h		;75d8   ; tres filas mas abajo
	ld (hl),a			;75da
	pop bc			;75db
	djnz cuesta_filas_4		;75dc
	ld a,(hl)			;75de
	sub 028h		;75df   ; la segunda fila
	ld (hl),a			;75e1
	inc hl			;75e2
	ld a,(hl)			;75e3
	sub 008h		;75e4   ; una casilla antes
	ld (hl),a			;75e6
	ld b,002h		;75e7   ; la segunda y la tercera
cuesta_filas_6:		; Seis flechas
	push bc			;75e9
	call sitio_vram		;75ea
	ld b,006h		;75ed   ; seis
cuesta_flecha_6:		; Una
	push iy		;75ef
	push bc			;75f1
	ld b,008h		;75f2   ; ocho bytes
cuesta_byte_6:		; Uno
	call cuesta_pinta_byte		;75f4
	djnz cuesta_byte_6		;75f7
	pop bc			;75f9
	pop iy		;75fa
	djnz cuesta_flecha_6		;75fc
	ld hl,0e002h		;75fe   ; 0xE002: fila del punto que se mira o se pinta (y la columna en 0xE003)
	ld a,(hl)			;7601
	add a,008h		;7602   ; la fila de abajo
	ld (hl),a			;7604
	pop bc			;7605
	djnz cuesta_filas_6		;7606
	jp cuesta		;7608   ; otra cuesta
cuesta_pinta_byte:		; Un byte de la flecha y su color
	ld a,(iy+000h)		;760b
	inc iy		;760e
	call 0004dh		;7610   ; BIOS WRTVRM - Writes data in VRAM
	ld a,0c2h		;7613   ; verde oscuro sobre verde medio
	ld de,02000h		;7615   ; los colores, 0x2000 por debajo
	push hl			;7618
	and a			;7619
L_761A:
	sbc hl,de		;761a
	call 0004dh		;761c   ; BIOS WRTVRM - Writes data in VRAM
	pop hl			;761f
	inc hl			;7620
	ret			;7621

; ----------------------------------------------------------------------
; DATOS dibujos_cuesta: Las cuatro flechas de las cuestas: izquierda, arriba,
;   derecha y abajo
;   0x7622..0x7642  (32 bytes)
DATA_dibujos_cuesta:
	defb 000h,006h,018h,020h,018h,006h,000h,000h	; 7622  ... ....
	defb 000h,010h,028h,028h,044h,044h,000h,000h	; 762a  ..((DD..
	defb 000h,030h,00ch,002h,00ch,030h,000h,000h	; 7632  .0...0..
	defb 000h,000h,044h,044h,028h,028h,010h,000h	; 763a  ..DD((..

; ======================================================================
; CODIGO 0x7642..0x7712  (208 bytes)
; ======================================================================


pisa_cuesta:		; Si la bola pisa una cuesta, cada 12 pasos tira de ella
	ld a,(0e056h)		;7642   ; 0xE056: fila de la bola (y la columna en 0xE057)
	add a,009h		;7645   ; el centro de la bola
	srl a		;7647   ; su fila entre ocho
	srl a		;7649
	srl a		;764b
	and 01fh		;764d
	ld b,a			;764f
	ld hl,0ea00h		;7650   ; 0xEA00: mapa de cuestas del green, 32 por fila
	ld de,00020h		;7653   ; 32 casillas por fila
pisa_fila:		; La suya
	add hl,de			;7656
	djnz pisa_fila		;7657
	ld a,(0e057h)		;7659   ; 0xE057: columna de la bola
	add a,007h		;765c   ; su columna entre ocho
	srl a		;765e
	srl a		;7660
	srl a		;7662
	and 01fh		;7664
	ld d,000h		;7666
	ld e,a			;7668
	add hl,de			;7669
	ld a,(hl)			;766a   ; la casilla del mapa
	and a			;766b
	ret z			;766c   ; no hay cuesta
	ld hl,0e092h		;766d   ; 0xE092: pasos sobre una cuesta hasta el siguiente tiron
	dec (hl)			;7670
	ret nz			;7671   ; aun no toca
	ld b,a			;7672   ; el tipo
	ld a,0eeh		;7673   ; 1 da la direccion 1, 2 la 20, 3 la 39 y 4 la 58
pisa_direccion:		; Un cuarto de vuelta por tipo
	add a,013h		;7675
	djnz pisa_direccion		;7677
	ld (0e08fh),a		;7679   ; hace de direccion del viento
	ld a,003h		;767c   ; sin efecto
	ld (0e090h),a		;767e   ; 0xE090: el efecto: 1 y 2 a la izquierda, 3 recto, 4 y 5 a la derecha, 6 hacia atras
	xor a			;7681
	ld (0e08dh),a		;7682   ; 0xE08D: 1 si la bola ya ha rebotado en un arbol
	ld a,00dh		;7685   ; y con el W1, para que el viento actue
	ld (0e055h),a		;7687   ; 0xE055: el palo: 1 PT, 2 SW, 3 PW, 4 a 10 los hierros 9 a 3, 11 W5, 12 W3, 13 W1; 15 el putter en el green
	call viento		;768a   ; tira de la bola como el viento, con mas fuerza cuanto mas despacio va
	ld a,00ch		;768d
	ld (0e092h),a		;768f   ; 0xE092: pasos sobre una cuesta hasta el siguiente tiron
	ret			;7692
roza_agujero:		; La bola ha rozado el agujero y ha salido: gira 9 direcciones alrededor de el
	push ix		;7693
	push iy		;7695
	ld c,001h		;7697   ; por donde lo ha pasado
	ld a,(0e07dh)		;7699   ; 0xE07D: centro del green: columna
	ld hl,0e057h		;769c   ; 0xE057: columna de la bola
	cp (hl)			;769f
	jr nc,roza_filas		;76a0   ; por la izquierda
	inc c			;76a2   ; por la derecha
roza_filas:		; Por arriba o por abajo
	ld a,(0e07ch)		;76a3   ; 0xE07C: centro del green: fila
	ld hl,0e056h		;76a6   ; 0xE056: fila de la bola (y la columna en 0xE057)
	cp (hl)			;76a9
	jr nc,roza_vuelta		;76aa   ; por arriba
	inc c			;76ac   ; por abajo
	inc c			;76ad
roza_vuelta:		; Por la izquierda, el 1 y el 76 se cambian
	bit 0,c		;76ae
	jr z,roza_corte		;76b0   ; por la derecha
	ld a,(0e059h)		;76b2   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
	cp 001h		;76b5
	jr nz,roza_vuelta_76		;76b7   ; no es la 1
	ld a,04ch		;76b9   ; la 76
	jr roza_cambia		;76bb
roza_vuelta_76:		; La 76
	cp 04ch		;76bd
	jr nz,roza_corte		;76bf
	ld a,001h		;76c1   ; la 1
roza_cambia:		; Se cambia
	ld (0e059h),a		;76c3   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
roza_corte:		; Desde que direccion gira hacia un lado o hacia el otro
	ld b,c			;76c6
	ld hl,l7711h		;76c7
roza_corte_busca:		; El suyo
	inc hl			;76ca
	djnz roza_corte_busca		;76cb
	ld a,(0e059h)		;76cd   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
	cp (hl)			;76d0
	jr nc,roza_mas		;76d1   ; desde ahi, hacia los numeros altos
	sub 009h		;76d3   ; nueve menos
	jr nc,roza_cero		;76d5
L_76D7:
	add a,04bh		;76d7   ; se pasa: mas 75
	jr roza_guarda		;76d9
roza_cero:		; El 0 no existe
	jr z,L_76D7		;76db
	jr roza_guarda		;76dd
roza_mas:		; Nueve mas
	add a,009h		;76df
	cp 04dh		;76e1
	jr c,roza_guarda		;76e3
	sub 04bh		;76e5   ; menos 75
roza_guarda:		; La direccion nueva
	ld (0e059h),a		;76e7   ; 0xE059: direccion de la bola, 1 a 76 (1 izquierda, 20 arriba, 39 derecha, 58 abajo)
	ld a,(0e091h)		;76ea   ; 0xE091: aviso entre rutinas: con boton 2 se vuelve atras; en el agua, ya ha botado; en el green, puede saltar
	and a			;76ed
	jr z,roza_pasos		;76ee   ; ya ha saltado
	ld a,(0e057h)		;76f0   ; un paso atras
	ld hl,0e063h		;76f3   ; 0xE063: -1, 0 o 1: hacia donde va en columnas
	sub (hl)			;76f6
	ld (0e057h),a		;76f7   ; 0xE057: columna de la bola
	ld a,(0e056h)		;76fa   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ld hl,0e064h		;76fd   ; 0xE064: -1, 0 o 1: hacia donde va en filas (en las lineas, el sentido)
	sub (hl)			;7700
	ld (0e056h),a		;7701   ; 0xE056: fila de la bola (y la columna en 0xE057)
roza_pasos:		; Los pasos otra vez
	call dibuja_flecha		;7704
	call sentido		;7707
	call hace_pasos		;770a
	pop iy		;770d
	pop ix		;770f
L_7711:
	ret			;7711

; ----------------------------------------------------------------------
; DATOS corte_agujero: Desde que direccion la bola que roza el agujero gira
;   hacia un lado o hacia el otro, segun por donde lo pasa
;   0x7712..0x7716  (4 bytes)
DATA_corte_agujero:
	defb 006h,022h,048h,02ch	; 7712

; ----------------------------------------------------------------------
; DATOS marca_principio: Un 0xFE delante del primer hoyo; el desempate cuenta
;   los 0xFE hacia atras, pero no llega hasta aqui
;   0x7716..0x7717  (1 bytes)
DATA_marca_principio:
	defb 0feh	; 7716

; ----------------------------------------------------------------------
; DATOS hoyo_1: Hoyo 1: par 4, 341 metros, contorno, relleno, salida, green,
;   bunkers, agua, el pino y los demas arboles; acaba en 0xFF 0xFE
;   0x7717..0x775a  (67 bytes)
DATA_hoyo_1:
	defb 004h,003h,004h,001h	; 7717
	defb 052h,03dh,057h,04dh,04bh,056h,054h,063h,046h,075h,04eh,08dh,071h,0a6h	; 771b  R=WMKVTcFuN.q.
	defb 085h,0a9h,08bh,0a0h,086h,098h,06fh,084h,06dh,072h,077h,062h,07dh,051h	; 7729  ......o.mrwb}Q
	defb 082h,040h,07ah,02fh,06ch,02bh,05dh,02fh,052h,03dh,0ffh	; 7737  .@z/l+]/R=.
	defb 04ah,077h,092h,0a0h,05eh,030h	; 7742
	defb 003h,04fh,068h,0ffh	; 7748
	defb 001h,06ah,048h,0ffh	; 774c
	defb 051h,058h	; 7750
	defb 068h,070h,078h,068h,078h,078h,0ffh,0feh	; 7752  hpxhxx..

; ----------------------------------------------------------------------
; DATOS cuestas_1: Las cuestas del green del hoyo 1: hacia donde baja (1
;   izquierda, 2 arriba, 3 derecha, 4 abajo) y donde (columna y fila, 4 bits
;   cada una); acaba en 0xFF 0xFE
;   0x775a..0x775c  (2 bytes)
DATA_cuestas_1:
	defb 0ffh,0feh	; 775a

; ----------------------------------------------------------------------
; DATOS hoyo_2: Hoyo 2: par 4, 322 metros, contorno, relleno, salida, green,
;   bunkers, agua, el pino y los demas arboles; acaba en 0xFF 0xFE
;   0x775c..0x779f  (67 bytes)
DATA_hoyo_2:
	defb 004h,003h,002h,002h	; 775c
	defb 090h,03fh,079h,05bh,061h,06bh,04fh,086h,04fh,0a0h,046h,0b1h,04ah,0c0h	; 7760  .?y[akO.O.F.J.
	defb 057h,0c6h,066h,0c2h,074h,0b2h,083h,087h,08fh,080h,09bh,07dh,09fh,073h	; 776e  W.f.t......}.s
	defb 09ch,063h,0a5h,047h,0a7h,03ah,09fh,032h,094h,035h,090h,03fh,0ffh	; 777c  .c.G.:.2.5.?.
	defb 04ah,0b4h,093h,038h,04ch,0a8h	; 7789
	defb 004h,042h,098h,001h,06fh,090h,0ffh	; 778f
	defb 0ffh	; 7796
	defb 055h,088h	; 7797
	defb 089h,068h,073h,078h,0ffh,0feh	; 7799

; ----------------------------------------------------------------------
; DATOS cuestas_2: Las cuestas del green del hoyo 2: hacia donde baja (1
;   izquierda, 2 arriba, 3 derecha, 4 abajo) y donde (columna y fila, 4 bits
;   cada una); acaba en 0xFF 0xFE
;   0x779f..0x77ad  (14 bytes)
DATA_cuestas_2:
	defb 001h,062h,001h,045h,001h,028h,001h,0e2h,001h,0c5h,001h,0a8h	; 779f  .b.E.(......
	defb 0ffh,0feh	; 77ab

; ----------------------------------------------------------------------
; DATOS hoyo_3: Hoyo 3: par 5, 503 metros, contorno, relleno, salida, green,
;   bunkers, agua, el pino y los demas arboles; acaba en 0xFF 0xFE
;   0x77ad..0x77e9  (60 bytes)
DATA_hoyo_3:
	defb 005h,005h,000h,003h	; 77ad
	defb 048h,02ch,068h,056h,055h,08dh,055h,0a3h,082h,0d1h,094h,0d7h,0a3h,0cbh	; 77b1  H,hVU.U.......
	defb 0a7h,0bah,095h,0aeh,07dh,0a9h,075h,093h,08dh,063h,08dh,049h,07ch,040h	; 77bf  ....}.u..c.I|@
	defb 056h,022h,04bh,022h,048h,02ch,0ffh	; 77cd
	defb 04ch,027h,043h,010h,08ch,0b8h	; 77d4
	defb 001h,05ah,048h,002h,04dh,080h,004h,07dh,0a8h,0ffh	; 77da  .ZH.M..}..
	defb 0ffh	; 77e4
	defb 067h,0a0h	; 77e5
	defb 0ffh,0feh	; 77e7

; ----------------------------------------------------------------------
; DATOS cuestas_3: Las cuestas del green del hoyo 3: hacia donde baja (1
;   izquierda, 2 arriba, 3 derecha, 4 abajo) y donde (columna y fila, 4 bits
;   cada una); acaba en 0xFF 0xFE
;   0x77e9..0x77f5  (12 bytes)
DATA_cuestas_3:
	defb 004h,088h,004h,032h,004h,0e2h,001h,0a5h,003h,065h	; 77e9  ...2.....e
	defb 0ffh,0feh	; 77f3

; ----------------------------------------------------------------------
; DATOS hoyo_4: Hoyo 4: par 3, 161 metros, contorno, relleno, salida, green,
;   bunkers, agua, el pino y los demas arboles; acaba en 0xFF 0xFE
;   0x77f5..0x782a  (53 bytes)
DATA_hoyo_4:
	defb 003h,001h,006h,001h	; 77f5
	defb 078h,04bh,066h,053h,061h,069h,06eh,077h,07dh,07eh,07dh,086h,08ah,07dh	; 77f9  xKfSainw}~}..}
	defb 08ah,071h,091h,063h,08ah,052h,078h,04bh,0ffh	; 7807  .q.c.RxK.
	defb 063h,062h,06fh,098h,06eh,050h	; 7810
	defb 001h,080h,048h,003h,05dh,058h,0ffh	; 7816
	defb 002h,05bh,080h,002h,07eh,078h,0ffh	; 781d
	defb 079h,068h	; 7824
	defb 079h,068h,0ffh,0feh	; 7826

; ----------------------------------------------------------------------
; DATOS cuestas_4: Las cuestas del green del hoyo 4: hacia donde baja (1
;   izquierda, 2 arriba, 3 derecha, 4 abajo) y donde (columna y fila, 4 bits
;   cada una); acaba en 0xFF 0xFE
;   0x782a..0x7838  (14 bytes)
DATA_cuestas_4:
	defb 002h,051h,003h,0a3h,004h,0f5h,001h,005h,004h,058h,001h,0aah	; 782a  .Q.......X..
	defb 0ffh,0feh	; 7836

; ----------------------------------------------------------------------
; DATOS hoyo_5: Hoyo 5: par 4, 288 metros, contorno, relleno, salida, green,
;   bunkers, agua, el pino y los demas arboles; acaba en 0xFF 0xFE
;   0x7838..0x7872  (58 bytes)
DATA_hoyo_5:
	defb 004h,002h,008h,008h	; 7838
	defb 053h,052h,05bh,06ch,052h,07ah,05ah,088h,055h,0a7h,05dh,0bah,06dh,0c0h	; 783c  SR[lRzZ.U.].m.
	defb 07dh,0b9h,07dh,093h,092h,07eh,092h,062h,07eh,049h,07eh,03fh,072h,039h	; 784a  }.}..~.b~I~?r9
	defb 05fh,03dh,053h,052h,0ffh	; 7858
	defb 055h,07ah,063h,0c8h,060h,040h	; 785d
	defb 001h,074h,038h,003h,04eh,040h,0ffh	; 7863
	defb 001h,04eh,060h,0ffh	; 786a
	defb 078h,058h	; 786e
	defb 0ffh,0feh	; 7870

; ----------------------------------------------------------------------
; DATOS cuestas_5: Las cuestas del green del hoyo 5: hacia donde baja (1
;   izquierda, 2 arriba, 3 derecha, 4 abajo) y donde (columna y fila, 4 bits
;   cada una); acaba en 0xFF 0xFE
;   0x7872..0x7882  (16 bytes)
DATA_cuestas_5:
	defb 003h,080h,001h,08ah,004h,085h,004h,023h,004h,027h,002h,0e3h,002h,0e7h	; 7872  .......#.'....
	defb 0ffh,0feh	; 7880

; ----------------------------------------------------------------------
; DATOS hoyo_6: Hoyo 6: par 4, 311 metros, contorno, relleno, salida, green,
;   bunkers, agua, el pino y los demas arboles; acaba en 0xFF 0xFE
;   0x7882..0x78c9  (71 bytes)
DATA_hoyo_6:
	defb 004h,003h,001h,001h	; 7882
	defb 06eh,07fh,083h,08ch,08eh,0a0h,080h,0b5h,072h,0b5h,061h,0a3h,050h,0a2h	; 7886  n.......r.a.P.
	defb 046h,08bh,046h,066h,05eh,057h,080h,04ch,094h,04ch,094h,05ah,06fh,077h	; 7894  F.Ff^W.L.L.Zow
	defb 06eh,07fh,0ffh	; 78a2
	defb 048h,07eh,094h,040h,074h,098h	; 78a5
	defb 003h,041h,068h,002h,06bh,088h,0ffh	; 78ab
	defb 0ffh	; 78b2
	defb 051h,088h	; 78b3
	defb 077h,070h,087h,068h,087h,078h,097h,070h,097h,080h,097h,060h,05dh,040h,06fh,038h,08ch,090h,0ffh,0feh	; 78b5  wp.h.x.p...`]@o8....

; ----------------------------------------------------------------------
; DATOS cuestas_6: Las cuestas del green del hoyo 6: hacia donde baja (1
;   izquierda, 2 arriba, 3 derecha, 4 abajo) y donde (columna y fila, 4 bits
;   cada una); acaba en 0xFF 0xFE
;   0x78c9..0x78d9  (16 bytes)
DATA_cuestas_6:
	defb 004h,023h,002h,028h,002h,06ah,004h,075h,004h,0c7h,002h,0a0h,002h,0e2h	; 78c9  .#.(.j.u......
	defb 0ffh,0feh	; 78d7

; ----------------------------------------------------------------------
; DATOS hoyo_7: Hoyo 7: par 5, 487 metros, contorno, relleno, salida, green,
;   bunkers, agua, el pino y los demas arboles; acaba en 0xFF 0xFE
;   0x78d9..0x7919  (64 bytes)
DATA_hoyo_7:
	defb 005h,004h,008h,007h	; 78d9
	defb 051h,0deh,040h,0cfh,04dh,0a9h,070h,076h,081h,02dh,094h,010h,0a7h,01bh	; 78dd  Q.@.M.pv.-....
	defb 0a7h,03dh,090h,04eh,087h,073h,087h,08eh,073h,09eh,05eh,0d5h,051h,0deh	; 78eb  .=.N.s..s.^.Q.
	defb 0ffh	; 78f9
	defb 045h,0c9h,041h,0c8h,08eh,018h	; 78fa
	defb 001h,071h,040h,003h,04fh,088h,001h,077h,080h,0ffh	; 7900  .q@.O..w..
	defb 001h,060h,0a8h,001h,05ah,0b8h,0ffh	; 790a
	defb 08bh,040h	; 7911
	defb 08fh,058h,08bh,068h,0ffh,0feh	; 7913

; ----------------------------------------------------------------------
; DATOS cuestas_7: Las cuestas del green del hoyo 7: hacia donde baja (1
;   izquierda, 2 arriba, 3 derecha, 4 abajo) y donde (columna y fila, 4 bits
;   cada una); acaba en 0xFF 0xFE
;   0x7919..0x7929  (16 bytes)
DATA_cuestas_7:
	defb 004h,032h,003h,070h,003h,085h,002h,028h,001h,09ah,004h,0e2h,002h,0e8h	; 7919  .2.p...(......
	defb 0ffh,0feh	; 7927

; ----------------------------------------------------------------------
; DATOS hoyo_8: Hoyo 8: par 3, 151 metros, contorno, relleno, salida, green,
;   bunkers, agua, el pino y los demas arboles; acaba en 0xFF 0xFE
;   0x7929..0x796a  (65 bytes)
DATA_hoyo_8:
	defb 003h,001h,005h,001h	; 7929
	defb 0afh,06dh,0afh,078h,09dh,080h,086h,078h,07ch,084h,075h,07dh,067h,08eh	; 792d  .m.x...x|.u}g.
	defb 05bh,088h,05ah,078h,061h,074h,059h,067h,064h,059h,082h,068h,0afh,06dh	; 793b  [.ZxatYgdY.h.m
	defb 0ffh	; 7949
	defb 05bh,07fh,0a0h,070h,05fh,060h	; 794a
	defb 001h,072h,070h,0ffh	; 7950
	defb 001h,041h,048h,001h,053h,040h,001h,041h,050h,001h,041h,068h,001h,041h,078h,0ffh	; 7954  .AH.S@.AP.Ah.Ax.
	defb 065h,078h	; 7964
	defb 065h,078h,0ffh,0feh	; 7966

; ----------------------------------------------------------------------
; DATOS cuestas_8: Las cuestas del green del hoyo 8: hacia donde baja (1
;   izquierda, 2 arriba, 3 derecha, 4 abajo) y donde (columna y fila, 4 bits
;   cada una); acaba en 0xFF 0xFE
;   0x796a..0x797a  (16 bytes)
DATA_cuestas_8:
	defb 001h,0e2h,002h,092h,004h,038h,003h,098h,002h,005h,001h,065h,004h,0c5h	; 796a  .....8.....e..
	defb 0ffh,0feh	; 7978

; ----------------------------------------------------------------------
; DATOS hoyo_9: Hoyo 9: par 4, 292 metros, contorno, relleno, salida, green,
;   bunkers, agua, el pino y los demas arboles; acaba en 0xFF 0xFE
;   0x797a..0x79a5  (43 bytes)
DATA_hoyo_9:
	defb 004h,002h,009h,002h	; 797a
	defb 054h,05ah,054h,077h,086h,0a1h,093h,098h,06dh,070h,073h,068h,078h,04eh	; 797e  TZTw....mpshxN
	defb 068h,044h,059h,04bh,054h,05ah,0ffh	; 798c
	defb 056h,05fh,094h,0b0h,05fh,048h	; 7993
	defb 0ffh	; 7999
	defb 001h,045h,060h,004h,06ch,068h,0ffh	; 799a
	defb 07ah,060h	; 79a1
	defb 0ffh,0feh	; 79a3

; ----------------------------------------------------------------------
; DATOS cuestas_9: Las cuestas del green del hoyo 9: hacia donde baja (1
;   izquierda, 2 arriba, 3 derecha, 4 abajo) y donde (columna y fila, 4 bits
;   cada una); acaba en 0xFF 0xFE
;   0x79a5..0x79b1  (12 bytes)
DATA_cuestas_9:
	defb 001h,042h,002h,048h,003h,085h,004h,0c2h,001h,0c8h	; 79a5  .B.H......
	defb 0ffh,0feh	; 79af

; ----------------------------------------------------------------------
; DATOS hoyo_10: Hoyo 10: par 4, 242 metros, contorno, relleno, salida, green,
;   bunkers, agua, el pino y los demas arboles; acaba en 0xFF 0xFE
;   0x79b1..0x79f0  (63 bytes)
DATA_hoyo_10:
	defb 004h,002h,004h,002h	; 79b1
	defb 078h,038h,068h,042h,068h,053h,072h,05fh,072h,06fh,05bh,076h,062h,086h	; 79b5  x8hBhSr_ro[vb.
	defb 058h,09bh,05bh,0b6h,06eh,0c6h,083h,0c6h,092h,0b6h,094h,09eh,084h,07ch	; 79c3  X.[.n........|
	defb 084h,057h,087h,042h,078h,038h,0ffh	; 79d1
	defb 05ah,0a2h,06fh,028h,070h,0a0h	; 79d8
	defb 002h,06bh,0b8h,0ffh	; 79de
	defb 001h,065h,080h,002h,04eh,080h,002h,07eh,080h,0ffh	; 79e2  .e..N..~..
	defb 049h,0a0h	; 79ec
	defb 0ffh,0feh	; 79ee

; ----------------------------------------------------------------------
; DATOS cuestas_10: Las cuestas del green del hoyo 10: hacia donde baja (1
;   izquierda, 2 arriba, 3 derecha, 4 abajo) y donde (columna y fila, 4 bits
;   cada una); acaba en 0xFF 0xFE
;   0x79f0..0x7a02  (18 bytes)
DATA_cuestas_10:
	defb 002h,015h,003h,052h,001h,058h,003h,0a0h,004h,095h,001h,0aah,004h,0e3h,004h,0e7h	; 79f0  ...R.X..........
	defb 0ffh,0feh	; 7a00

; ----------------------------------------------------------------------
; DATOS hoyo_11: Hoyo 11: par 5, 559 metros, contorno, relleno, salida, green,
;   bunkers, agua, el pino y los demas arboles; acaba en 0xFF 0xFE
;   0x7a02..0x7a53  (81 bytes)
DATA_hoyo_11:
	defb 005h,005h,005h,009h	; 7a02
	defb 0a9h,017h,0a1h,010h,05dh,039h,047h,05ch,047h,07eh,040h,0a9h,050h,0bah	; 7a06  ....]9G\G~@.P.
	defb 05dh,0b4h,06bh,0bah,089h,0d7h,08eh,0cdh,09ah,0d7h,0a7h,0c8h,0a7h,0b6h	; 7a14  ].k...........
	defb 094h,0b5h,087h,0abh,079h,0abh,065h,093h,059h,078h,070h,049h,07fh,049h	; 7a22  ....y.e.YxpI.I
	defb 07fh,036h,0a9h,017h,0ffh	; 7a30
	defb 043h,09ch,0a0h,010h,097h,0b0h	; 7a35
	defb 003h,067h,020h,003h,06bh,0b8h,002h,042h,040h,0ffh	; 7a3b  .g .k..B@.
	defb 003h,054h,088h,0ffh	; 7a45
	defb 078h,098h	; 7a49
	defb 043h,098h,07bh,0b8h,08eh,0a0h,0ffh,0feh	; 7a4b  C.{.....

; ----------------------------------------------------------------------
; DATOS cuestas_11: Las cuestas del green del hoyo 11: hacia donde baja (1
;   izquierda, 2 arriba, 3 derecha, 4 abajo) y donde (columna y fila, 4 bits
;   cada una); acaba en 0xFF 0xFE
;   0x7a53..0x7a63  (16 bytes)
DATA_cuestas_11:
	defb 001h,005h,001h,061h,001h,065h,001h,069h,002h,0c1h,004h,0c9h,003h,0f5h	; 7a53  ...a.e.i......
	defb 0ffh,0feh	; 7a61

; ----------------------------------------------------------------------
; DATOS hoyo_12: Hoyo 12: par 4, 295 metros, contorno, relleno, salida, green,
;   bunkers, agua, el pino y los demas arboles; acaba en 0xFF 0xFE
;   0x7a63..0x7a9b  (56 bytes)
DATA_hoyo_12:
	defb 004h,002h,009h,005h	; 7a63
	defb 090h,074h,081h,081h,081h,0a3h,090h,0b1h,09ah,090h,090h,074h,0ffh	; 7a67  .t.........t.
	defb 082h,092h,084h,0b8h,06ch,040h	; 7a74
	defb 001h,07ch,038h,002h,056h,058h,003h,08eh,070h,0ffh	; 7a7a  .|8.VX..p.
	defb 002h,08ah,050h,001h,060h,060h,001h,060h,078h,002h,066h,058h,0ffh	; 7a84  ..P.``.`x.fX.
	defb 088h,048h	; 7a91
	defb 05ah,048h,05dh,038h,06bh,028h,0ffh,0feh	; 7a93  ZH]8k(..

; ----------------------------------------------------------------------
; DATOS cuestas_12: Las cuestas del green del hoyo 12: hacia donde baja (1
;   izquierda, 2 arriba, 3 derecha, 4 abajo) y donde (columna y fila, 4 bits
;   cada una); acaba en 0xFF 0xFE
;   0x7a9b..0x7aa9  (14 bytes)
DATA_cuestas_12:
	defb 003h,013h,002h,037h,004h,083h,002h,0e2h,001h,0c6h,003h,09ah	; 7a9b  ...7........
	defb 0ffh,0feh	; 7aa7

; ----------------------------------------------------------------------
; DATOS hoyo_13: Hoyo 13: par 4, 353 metros, contorno, relleno, salida, green,
;   bunkers, agua, el pino y los demas arboles; acaba en 0xFF 0xFE
;   0x7aa9..0x7ae0  (55 bytes)
DATA_hoyo_13:
	defb 004h,003h,005h,003h	; 7aa9
	defb 089h,04ch,078h,055h,078h,066h,063h,071h,070h,086h,058h,099h,053h,0c1h	; 7aad  .LxUxfcqp.X.S.
	defb 065h,0cch,07fh,0c5h,07ch,0a7h,08dh,07dh,093h,051h,089h,04ch,0ffh	; 7abb  e...|..}.Q.L.
	defb 055h,0b4h,08bh,030h,062h,0b0h	; 7ac8
	defb 001h,072h,0b0h,003h,052h,0b0h,002h,058h,098h,003h,086h,058h,0ffh	; 7ace  .r..R..X...X.
	defb 0ffh	; 7adb
	defb 06bh,090h	; 7adc
	defb 0ffh,0feh	; 7ade

; ----------------------------------------------------------------------
; DATOS cuestas_13: Las cuestas del green del hoyo 13: hacia donde baja (1
;   izquierda, 2 arriba, 3 derecha, 4 abajo) y donde (columna y fila, 4 bits
;   cada una); acaba en 0xFF 0xFE
;   0x7ae0..0x7af2  (18 bytes)
DATA_cuestas_13:
	defb 003h,013h,003h,017h,004h,061h,001h,065h,002h,069h,002h,0c1h,003h,0c5h,004h,0c9h	; 7ae0  .....a.e.i......
	defb 0ffh,0feh	; 7af0

; ----------------------------------------------------------------------
; DATOS hoyo_14: Hoyo 14: par 3, 158 metros, contorno, relleno, salida, green,
;   bunkers, agua, el pino y los demas arboles; acaba en 0xFF 0xFE
;   0x7af2..0x7b1e  (44 bytes)
DATA_hoyo_14:
	defb 003h,001h,005h,008h	; 7af2
	defb 062h,08fh,080h,0b1h,09fh,093h,082h,05fh,062h,08fh,0ffh	; 7af6  b......_b..
	defb 06ah,08fh,075h,050h,079h,090h	; 7b01
	defb 004h,06ch,0a8h,0ffh	; 7b07
	defb 001h,05bh,068h,001h,080h,060h,001h,083h,070h,001h,05ah,078h,0ffh	; 7b0b  .[h..`..p.Zx.
	defb 05bh,098h	; 7b18
	defb 05bh,098h,0ffh,0feh	; 7b1a

; ----------------------------------------------------------------------
; DATOS cuestas_14: Las cuestas del green del hoyo 14: hacia donde baja (1
;   izquierda, 2 arriba, 3 derecha, 4 abajo) y donde (columna y fila, 4 bits
;   cada una); acaba en 0xFF 0xFE
;   0x7b1e..0x7b34  (22 bytes)
DATA_cuestas_14:
	defb 002h,049h,002h,0c9h,001h,08ah,004h,088h,001h,036h,003h,0d6h,002h,084h,003h,032h,001h,0d2h,003h,080h	; 7b1e  .I.......6.....2....
	defb 0ffh,0feh	; 7b32

; ----------------------------------------------------------------------
; DATOS hoyo_15: Hoyo 15: par 4, 300 metros, contorno, relleno, salida, green,
;   bunkers, agua, el pino y los demas arboles; acaba en 0xFF 0xFE
;   0x7b34..0x7b73  (63 bytes)
DATA_hoyo_15:
	defb 004h,003h,000h,000h	; 7b34
	defb 048h,060h,051h,074h,06dh,08ah,094h,099h,0a4h,096h,09ch,087h,064h,046h	; 7b38  H`Qtm.......dF
	defb 04dh,046h,048h,060h,0ffh	; 7b46
	defb 04ah,05bh,0a0h,0b0h,04eh,048h	; 7b4b
	defb 0ffh	; 7b51
	defb 001h,082h,050h,002h,06dh,050h,002h,04dh,058h,004h,086h,068h,004h,087h,078h,004h,087h,088h,004h,083h,098h,004h,07dh,0a8h,0ffh	; 7b52  ..P.mP.MX..h..x.......}..
	defb 05fh,070h	; 7b6b
	defb 043h,078h,051h,088h,0ffh,0feh	; 7b6d

; ----------------------------------------------------------------------
; DATOS cuestas_15: Las cuestas del green del hoyo 15: hacia donde baja (1
;   izquierda, 2 arriba, 3 derecha, 4 abajo) y donde (columna y fila, 4 bits
;   cada una); acaba en 0xFF 0xFE
;   0x7b73..0x7b83  (16 bytes)
DATA_cuestas_15:
	defb 004h,0b5h,001h,098h,001h,0a2h,004h,072h,002h,055h,004h,068h,003h,085h	; 7b73  .......r.U.h..
	defb 0ffh,0feh	; 7b81

; ----------------------------------------------------------------------
; DATOS hoyo_16: Hoyo 16: par 4, 338 metros, contorno, relleno, salida, green,
;   bunkers, agua, el pino y los demas arboles; acaba en 0xFF 0xFE
;   0x7b83..0x7bc5  (66 bytes)
DATA_hoyo_16:
	defb 004h,003h,003h,008h	; 7b83
	defb 090h,057h,090h,07bh,06dh,07bh,068h,083h,06ch,0a5h,062h,0aeh,05eh,0bdh	; 7b87  .W.{m{h.l.b.^.
	defb 050h,0bdh,040h,0a4h,04bh,08ch,051h,08ch,055h,072h,076h,066h,08bh,049h	; 7b95  P.@.K.Q.Urvf.I
	defb 095h,04eh,090h,057h,0ffh	; 7ba3
	defb 044h,0a1h,0a0h,040h,04eh,0a0h	; 7ba8
	defb 001h,05fh,098h,001h,088h,058h,003h,03eh,088h,0ffh	; 7bae  ._...X.>..
	defb 0ffh	; 7bb8
	defb 058h,088h	; 7bb9
	defb 05ah,078h,06ah,080h,06ah,060h,071h,050h,0ffh,0feh	; 7bbb  Zxj.j`qP..

; ----------------------------------------------------------------------
; DATOS cuestas_16: Las cuestas del green del hoyo 16: hacia donde baja (1
;   izquierda, 2 arriba, 3 derecha, 4 abajo) y donde (columna y fila, 4 bits
;   cada una); acaba en 0xFF 0xFE
;   0x7bc5..0x7bd5  (16 bytes)
DATA_cuestas_16:
	defb 003h,032h,003h,036h,002h,080h,004h,084h,002h,088h,001h,0d2h,001h,0d6h	; 7bc5  .2.6..........
	defb 0ffh,0feh	; 7bd3

; ----------------------------------------------------------------------
; DATOS hoyo_17: Hoyo 17: par 3, 175 metros, contorno, relleno, salida, green,
;   bunkers, agua, el pino y los demas arboles; acaba en 0xFF 0xFE
;   0x7bd5..0x7bfd  (40 bytes)
DATA_hoyo_17:
	defb 003h,001h,007h,005h	; 7bd5
	defb 0afh,07ah,0a2h,058h,07ah,06bh,07ah,08dh,09fh,0a2h,0afh,07ah,0ffh	; 7bd9  .z.Xzkz....z.
	defb 07bh,07ch,047h,088h,092h,068h	; 7be6
	defb 0ffh	; 7bec
	defb 001h,061h,060h,001h,061h,078h,001h,073h,088h,0ffh	; 7bed  .a`.ax.s..
	defb 071h,080h	; 7bf7
	defb 071h,080h,0ffh,0feh	; 7bf9

; ----------------------------------------------------------------------
; DATOS cuestas_17: Las cuestas del green del hoyo 17: hacia donde baja (1
;   izquierda, 2 arriba, 3 derecha, 4 abajo) y donde (columna y fila, 4 bits
;   cada una); acaba en 0xFF 0xFE
;   0x7bfd..0x7c13  (22 bytes)
DATA_cuestas_17:
	defb 001h,023h,001h,027h,002h,075h,002h,095h,002h,060h,002h,0a0h,004h,06ah,004h,0aah,003h,0e3h,003h,0e7h	; 7bfd  .#.'.u...`...j......
	defb 0ffh,0feh	; 7c11

; ----------------------------------------------------------------------
; DATOS hoyo_18: Hoyo 18: par 5, 445 metros, contorno, relleno, salida, green,
;   bunkers, agua, el pino y los demas arboles; acaba en 0xFF 0xFE
;   0x7c13..0x7c3d  (42 bytes)
DATA_hoyo_18:
	defb 005h,004h,004h,005h	; 7c13
	defb 058h,03ch,07bh,079h,06ah,0a1h,086h,0d7h,0a7h,0c3h,0a7h,06ch,066h,02fh	; 7c17  X<{yj......lf/
	defb 058h,03ch,0ffh	; 7c25
	defb 05fh,03ah,041h,010h,085h,0b0h	; 7c28
	defb 001h,085h,040h,001h,06bh,068h,0ffh	; 7c2e
	defb 001h,07ah,090h,0ffh	; 7c35
	defb 066h,090h	; 7c39
	defb 0ffh,0feh	; 7c3b

; ----------------------------------------------------------------------
; DATOS cuestas_18: Las cuestas del green del hoyo 18: hacia donde baja (1
;   izquierda, 2 arriba, 3 derecha, 4 abajo) y donde (columna y fila, 4 bits
;   cada una); acaba en 0xFF 0xFE
;   0x7c3d..0x7c4d  (16 bytes)
DATA_cuestas_18:
	defb 001h,015h,001h,085h,001h,0f5h,003h,051h,004h,0c1h,002h,049h,001h,0b9h	; 7c3d  .......Q...I..
	defb 0ffh,0feh	; 7c4b

; ----------------------------------------------------------------------
; DATOS marca_final: Un 0xFC detras del ultimo hoyo: no lo mira nadie
;   0x7c4d..0x7c4e  (1 bytes)
DATA_marca_final:
	defb 0fch	; 7c4d

; ======================================================================
; CODIGO 0x7c4e..0x7c57  (9 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== LA TARJETA =====
; ----------------------------------------------------------------------
pone_cartel:		; Un cartel de nueve letras en la fila del titulo
	ld de,0ec14h		;7c4e
	ld bc,00009h		;7c51   ; nueve letras
	ldir		;7c54
	ret			;7c56

; ----------------------------------------------------------------------
; DATOS cartel_fin: "GAME OVER" para la tarjeta
;   0x7c57..0x7c60  (9 bytes)
DATA_cartel_fin:
	defb 040h,03ah,046h,03eh,054h,048h,04fh,03eh,04bh	; 7c57  @:F>THO>K

; ----------------------------------------------------------------------
; DATOS cartel_mitad: "HALF TIME" para la tarjeta
;   0x7c60..0x7c69  (9 bytes)
DATA_cartel_mitad:
	defb 041h,03ah,045h,03fh,054h,04dh,042h,046h,03eh	; 7c60  A:E?TMBF>

; ----------------------------------------------------------------------
; DATOS cartel_desempate: "PLAY OFF" para la tarjeta
;   0x7c69..0x7c72  (9 bytes)
DATA_cartel_desempate:
	defb 049h,045h,03ah,052h,054h,048h,03fh,03fh,054h	; 7c69  IE:RTH??T

; ----------------------------------------------------------------------
; DATOS cartel_pulsa: "PUSH SPACE KEY" para la tarjeta
;   0x7c72..0x7c80  (14 bytes)
DATA_cartel_pulsa:
	defb 019h,01eh,01ch,011h,024h,01ch,019h,00ah,00ch,00eh,024h,014h,00eh,022h	; 7c72  ....$.....$.."

; ======================================================================
; CODIGO 0x7c80..0x7f5a  (730 bytes)
; ======================================================================


tarjeta:		; La tarjeta, tras los hoyos 9 y 18: golpes de cada hoyo, sumas, el mejor resultado y un cartel que baja
	call apaga_pantalla		;7c80
	call borra_sprites		;7c83   ; sin sprites
	ld hl,03cc0h		;7c86   ; el campo, en blanco
	ld bc,00240h		;7c89
	ld a,024h		;7c8c
	call 00056h		;7c8e   ; BIOS FILVRM - Fills VRAM with value
	call quita_viento		;7c91
	call borra_mensaje		;7c94
	ld hl,02000h		;7c97   ; las letras del primer tercio
	ld de,0e100h		;7c9a   ; pasan por la RAM
	ld bc,00800h		;7c9d
	call 00059h		;7ca0   ; BIOS LDIRMV - Block transfers to memory from VRAM
	ld hl,0e100h		;7ca3   ; 0xE100: puntos del contorno, copiados a RAM
	ld de,02800h		;7ca6   ; al segundo tercio
	ld bc,00800h		;7ca9
	call 0005ch		;7cac   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0e100h		;7caf   ; 0xE100: puntos del contorno, copiados a RAM
	ld de,03000h		;7cb2   ; y al tercero
	ld bc,00800h		;7cb5
	call 0005ch		;7cb8   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,00800h		;7cbb   ; sus colores
	ld bc,01000h		;7cbe   ; los dos tercios
	ld a,031h		;7cc1   ; verde claro sobre negro
	call 00056h		;7cc3   ; BIOS FILVRM - Fills VRAM with value
	ld hl,00980h		;7cc6   ; las cifras y las letras que van en otro color
	ld bc,00180h		;7cc9
	ld a,0f1h		;7ccc   ; blanco sobre negro
	call 00056h		;7cce   ; BIOS FILVRM - Fills VRAM with value
	ld hl,00b00h		;7cd1   ; las rojas
	ld bc,00180h		;7cd4
	ld a,081h		;7cd7   ; rojo sobre negro
	call 00056h		;7cd9   ; BIOS FILVRM - Fills VRAM with value
	ld hl,01180h		;7cdc   ; y en el tercer tercio
	ld bc,00180h		;7cdf
	ld a,0f1h		;7ce2
	call 00056h		;7ce4   ; BIOS FILVRM - Fills VRAM with value
	ld hl,01300h		;7ce7
	ld bc,00180h		;7cea
	ld a,081h		;7ced
	call 00056h		;7cef   ; BIOS FILVRM - Fills VRAM with value
	ld hl,07f82h		;7cf2   ; "Hole" y "Par", con sus letras
	ld de,02780h		;7cf5
	ld bc,00048h		;7cf8
	call 0005ch		;7cfb   ; BIOS LDIRVM - Block transfers to VRAM from memory | al caracter 0xF0 del primer tercio
	ld hl,00780h		;7cfe
	ld bc,00048h		;7d01
	ld a,031h		;7d04   ; verde claro
	call 00056h		;7d06   ; BIOS FILVRM - Fills VRAM with value
	ld hl,03ce1h		;7d09   ; la cabecera, a la izquierda
	ld ix,07f5ah		;7d0c
	call pinta_texto		;7d10
	ld hl,03cf0h		;7d13   ; y a la derecha
	ld ix,07f5ah		;7d16
	call pinta_texto		;7d1a
	ld hl,03d22h		;7d1d   ; los hoyos
	ld ix,07717h		;7d20   ; sus datos
	ld iy,0e901h		;7d24   ; los golpes
	ld b,012h		;7d28   ; 18 hoyos
	xor a			;7d2a
	ld (0e07bh),a		;7d2b   ; 0xE07B: contador de uso general: matas del borde, pasos hasta salir del agua, sumas de la tarjeta, bola en el agujero
tarjeta_hoyo:		; Un hoyo: numero, metros, par y los golpes de cada uno
	push bc			;7d2e
	ld a,013h		;7d2f
	sub b			;7d31   ; su numero
	cp 00ah		;7d32
	jr c,tarjeta_unidades		;7d34   ; una cifra
	sub 00ah		;7d36
	push af			;7d38
	dec hl			;7d39
	ld a,001h		;7d3a   ; el 1
	call tarjeta_letra		;7d3c
	inc hl			;7d3f
	pop af			;7d40
tarjeta_unidades:		; La otra cifra
	call tarjeta_letra		;7d41
	ld a,(ix+000h)		;7d44   ; el par, para luego
	push af			;7d47
	inc hl			;7d48
	inc hl			;7d49
	ld b,003h		;7d4a   ; las tres cifras de los metros
tarjeta_metros:		; Una cifra
	ld a,(ix+001h)		;7d4c
	call tarjeta_letra		;7d4f
	inc ix		;7d52
	inc hl			;7d54
	djnz tarjeta_metros		;7d55
	inc hl			;7d57
	pop af			;7d58
	call tarjeta_letra		;7d59   ; el par
	push hl			;7d5c
	ld hl,0e07bh		;7d5d   ; 0xE07B: contador de uso general: matas del borde, pasos hasta salir del agua, sumas de la tarjeta, bola en el agujero
	add a,(hl)			;7d60   ; y a la suma
	ld (hl),a			;7d61
	pop hl			;7d62
	inc hl			;7d63
	inc hl			;7d64
	call tarjeta_golpes		;7d65   ; los golpes
	ld de,00014h		;7d68   ; la fila siguiente
	add hl,de			;7d6b
	call salta_hoyo		;7d6c   ; salta los datos hasta el hoyo siguiente
	pop bc			;7d6f
	ld a,b			;7d70
	cp 00ah		;7d71   ; tras el noveno
	jr nz,tarjeta_sigue		;7d73
	ld de,00111h		;7d75   ; arriba otra vez, a la columna de la derecha
	and a			;7d78
	sbc hl,de		;7d79
	push hl			;7d7b
	push ix		;7d7c
	ld hl,03e63h		;7d7e   ; OUT, la suma de los nueve primeros
	ld ix,07f69h		;7d81
	call pinta_texto		;7d85
	ld a,(0e07bh)		;7d88   ; 0xE07B: contador de uso general: matas del borde, pasos hasta salir del agua, sumas de la tarjeta, bola en el agujero
	ld (0e091h),a		;7d8b   ; 0xE091: aviso entre rutinas: con boton 2 se vuelve atras; en el agua, ya ha botado; en el green, puede saltar
	call tarjeta_suma		;7d8e
	xor a			;7d91
	ld (0e07bh),a		;7d92   ; a cero para los otros nueve
	pop ix		;7d95
	pop hl			;7d97
tarjeta_sigue:		; Otro hoyo
	djnz tarjeta_hoyo		;7d98
	ld hl,03e72h		;7d9a   ; IN, la suma de los nueve ultimos
	ld ix,07f6dh		;7d9d
	call pinta_texto		;7da1
	call tarjeta_suma		;7da4
	ld hl,03ea1h		;7da7   ; TOTAL
	ld ix,07f71h		;7daa
	call pinta_texto		;7dae
	ld a,048h		;7db1   ; el par del campo, 72, puesto a mano
	inc hl			;7db3
	inc hl			;7db4
	call tarjeta_dos_cifras		;7db5
	ld hl,03eb1h		;7db8   ; BEST SCORE
	ld ix,07f77h		;7dbb
	call pinta_texto		;7dbf
	ld b,009h		;7dc2   ; los golpes del 1 en los nueve primeros
	ld hl,0e901h		;7dc4   ; 0xE901: la tarjeta: 18 hoyos del jugador 1 y, en 0xE913, los del 2
	call suma_golpes		;7dc7
	ld hl,03e6bh		;7dca
	call tarjeta_dos_cifras		;7dcd
	ld b,009h		;7dd0   ; los del 2
	ld hl,0e913h		;7dd2
	call suma_golpes		;7dd5
	ld hl,03e6eh		;7dd8
	call tarjeta_dos_cifras		;7ddb
	ld b,009h		;7dde   ; los del 1 en los nueve ultimos
	ld hl,0e90ah		;7de0
	call suma_golpes		;7de3
	ld hl,03e7ah		;7de6
	call tarjeta_dos_cifras		;7de9
	ld b,009h		;7dec   ; los del 2
	ld hl,0e91ch		;7dee
	call suma_golpes		;7df1
	ld hl,03e7dh		;7df4
	call tarjeta_dos_cifras		;7df7
	ld b,012h		;7dfa   ; el total del 1
	ld hl,0e901h		;7dfc   ; 0xE901: la tarjeta: 18 hoyos del jugador 1 y, en 0xE913, los del 2
	call suma_golpes		;7dff
	ld hl,03eabh		;7e02
	ld (0e056h),a		;7e05   ; 0xE056: fila de la bola (y la columna en 0xE057)
	call tarjeta_dos_cifras		;7e08
	ld b,012h		;7e0b   ; y el del 2
	ld hl,0e913h		;7e0d
	call suma_golpes		;7e10
	ld hl,03eaeh		;7e13
	ld (0e09bh),a		;7e16   ; 0xE09B: la bola del otro jugador (fila, columna)
	call tarjeta_dos_cifras		;7e19
	ld hl,03c00h		;7e1c   ; el panel se guarda en la RAM
	ld de,0eb00h		;7e1f
	ld bc,000c0h		;7e22
	call 00059h		;7e25   ; BIOS LDIRMV - Block transfers to memory from VRAM
	ld hl,0ebc0h		;7e28   ; y debajo, seis filas de espacios
	ld de,0ebc1h		;7e2b
	ld bc,000c0h		;7e2e
	ld (hl),024h		;7e31
	ldir		;7e33
	ld hl,03c2ah		;7e35   ; las dos primeras filas del panel, 1P y 2P y SCORE, al final de lo que sube
	ld de,0ec02h		;7e38
	ld bc,0000fh		;7e3b
	call 00059h		;7e3e   ; BIOS LDIRMV - Block transfers to memory from VRAM
	ld hl,03c0ah		;7e41   ; la de los rotulos
	ld de,0ebe2h		;7e44
	ld bc,0000fh		;7e47
	call 00059h		;7e4a   ; BIOS LDIRMV - Block transfers to memory from VRAM
	ld hl,07c72h		;7e4d   ; PUSH SPACE KEY
	ld de,0ec48h		;7e50
	ld bc,0000eh		;7e53
	ldir		;7e56
	ld hl,07c60h		;7e58   ; HALF TIME
	call pone_cartel		;7e5b
	ld a,(0e082h)		;7e5e   ; 0xE082: el hoyo que toca, 19 al acabar
	cp 013h		;7e61   ; no es el final
	jr nz,tarjeta_pinta		;7e63
	ld hl,07c57h		;7e65   ; GAME OVER
	call pone_cartel		;7e68
	ld a,(0e056h)		;7e6b   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ld hl,0e099h		;7e6e   ; 0xE099: el mejor resultado de 18 hoyos; empieza en 72
	cp (hl)			;7e71
	jr nc,tarjeta_mejor_2		;7e72   ; no mejora
	ld (0e099h),a		;7e74   ; mejor resultado
tarjeta_mejor_2:		; Y el del 2
	ld a,(0e09bh)		;7e77   ; 0xE09B: la bola del otro jugador (fila, columna)
	and a			;7e7a
	jr z,tarjeta_empate		;7e7b   ; no hay segundo
	cp (hl)			;7e7d
	jr nc,tarjeta_empate		;7e7e
	ld (0e099h),a		;7e80   ; mejor resultado
tarjeta_empate:		; Empate
	ld a,(0e056h)		;7e83   ; 0xE056: fila de la bola (y la columna en 0xE057)
	ld hl,0e09bh		;7e86   ; 0xE09B: la bola del otro jugador (fila, columna)
	cp (hl)			;7e89
	jr nz,tarjeta_pinta		;7e8a   ; no
	ld hl,07c69h		;7e8c   ; PLAY OFF
	call pone_cartel		;7e8f
tarjeta_pinta:		; El mejor, y se enciende
	ld hl,03ebdh		;7e92
	ld a,(0e099h)		;7e95   ; 0xE099: el mejor resultado de 18 hoyos; empieza en 72
	call tarjeta_dos_cifras		;7e98
	call enciende_pantalla		;7e9b
	ld b,007h		;7e9e   ; siete pasos
	ld hl,0eb00h		;7ea0
tarjeta_baja:		; El panel sube una fila cada vez y deja paso al cartel
	push bc			;7ea3
	push hl			;7ea4
	ld de,03c00h		;7ea5
	ld bc,000c0h		;7ea8
	call 0005ch		;7eab   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld b,032h		;7eae   ; un tercio de segundo
	call espera		;7eb0
	pop hl			;7eb3
	pop bc			;7eb4
	ld de,00020h		;7eb5   ; la fila siguiente
	add hl,de			;7eb8
	djnz tarjeta_baja		;7eb9
	xor a			;7ebb   ; con cualquiera de los dos mandos
	ld (0e0a9h),a		;7ebc   ; 0xE0A9: 0 en los menus: valen los dos mandos a la vez
tarjeta_espera:		; Hasta que se pulse
	call lee_mandos		;7ebf
	ld a,(0e008h)		;7ec2   ; 0xE008: botones: bit 0 el 1 (espacio, Z, A), bit 1 el 2 (X, B)
	and a			;7ec5
	jr z,tarjeta_espera		;7ec6
	call apaga_pantalla		;7ec8
	ld hl,0eb00h		;7ecb   ; el panel otra vez
	ld de,03c00h		;7ece
	ld bc,000c0h		;7ed1
	call 0005ch		;7ed4   ; BIOS LDIRVM - Block transfers to VRAM from memory
	call casillas_campo		;7ed7
	ld hl,0e0a9h		;7eda   ; 0xE0A9: 0 en los menus: valen los dos mandos a la vez
	inc (hl)			;7edd
	ret			;7ede
tarjeta_suma:		; Dos cifras: la suma de 0xE07B
	inc hl			;7edf
	inc hl			;7ee0
	push hl			;7ee1
	ld a,(0e07bh)		;7ee2   ; 0xE07B: contador de uso general: matas del borde, pasos hasta salir del agua, sumas de la tarjeta, bola en el agujero
	ld h,000h		;7ee5
	ld l,a			;7ee7
	ld a,00ah		;7ee8   ; entre diez
	call divide		;7eea
	ld c,l			;7eed
	pop hl			;7eee
	call tarjeta_letra		;7eef   ; las unidades
	dec hl			;7ef2
	ld a,c			;7ef3   ; y las decenas
	call tarjeta_letra		;7ef4
	ret			;7ef7
tarjeta_dos_cifras:		; A en dos o tres cifras, o un "-" si es 0
	and a			;7ef8
	jr z,tarjeta_guion		;7ef9   ; nadie ha jugado
	push hl			;7efb
	ld h,000h		;7efc
	ld l,a			;7efe
	ld a,00ah		;7eff   ; entre diez
	call divide		;7f01
	ld b,l			;7f04   ; las decenas
	pop hl			;7f05
	call tarjeta_letra		;7f06   ; las unidades
	dec hl			;7f09
	ld a,b			;7f0a
	and a			;7f0b
	jr z,L_7F1D		;7f0c   ; no hay decenas
	cp 00ah		;7f0e
	jr c,tarjeta_decenas		;7f10   ; menos de cien
	sub 00ah		;7f12   ; de 100 en adelante
	call tarjeta_letra		;7f14
	dec hl			;7f17
	ld a,001h		;7f18   ; un 1 delante
tarjeta_decenas:		; Las decenas
	call tarjeta_letra		;7f1a
L_7F1D:
	ret			;7f1d
tarjeta_golpes:		; Los golpes de los dos en un hoyo
	ld a,(iy+000h)		;7f1e
	call tarjeta_un_golpe		;7f21
	inc hl			;7f24
	inc hl			;7f25
	ld a,(iy+012h)		;7f26   ; los del 2, 18 bytes mas alla
	inc iy		;7f29
	call tarjeta_un_golpe		;7f2b
	ret			;7f2e
tarjeta_un_golpe:		; Uno; 0xFF es que no se ha jugado
	cp 0ffh		;7f2f
	jr nz,tarjeta_golpes_10		;7f31
	inc hl			;7f33
tarjeta_guion:		; Un "-"
	ld a,02dh		;7f34
	call tarjeta_letra		;7f36
	ret			;7f39
tarjeta_golpes_10:		; De 10 en adelante, un 1 delante
	cp 00ah		;7f3a
	jr c,tarjeta_golpes_unidad		;7f3c   ; una sola cifra
	push af			;7f3e
	ld a,001h		;7f3f
	call tarjeta_letra		;7f41
	pop af			;7f44
	sub 00ah		;7f45   ; las unidades
tarjeta_golpes_unidad:		; Y la otra cifra
	inc hl			;7f47
	call tarjeta_letra		;7f48
	ret			;7f4b
salta_hoyo:		; IX al hoyo siguiente: dos 0xFE mas alla
	ld b,002h		;7f4c
salta_hoyo_byte:		; Un byte
	ld a,(ix+000h)		;7f4e
	inc ix		;7f51
	cp 0feh		;7f53   ; un final
	jr nz,salta_hoyo_byte		;7f55
	djnz salta_hoyo_byte		;7f57   ; el del campo y el del green
	ret			;7f59

; ----------------------------------------------------------------------
; DATOS cabecera_tarjeta: La cabecera de la tarjeta: "Hole Par" con dibujos
;   propios (0xF0-0xF8), "1P" y "2P"
;   0x7f5a..0x7f69  (15 bytes)
DATA_cabecera_tarjeta:
	defb 0f0h,0f1h,0f2h,0f3h,0f4h,0f5h,0f6h,0f7h,0f8h,001h,019h,024h,032h,049h,07ah	; 7f5a  ...........$2Iz

; ----------------------------------------------------------------------
; DATOS textos_tarjeta: "OUT", "IN", "TOTAL" y "BEST SCORE"
;   0x7f69..0x7f82  (25 bytes)
DATA_textos_tarjeta:
	defb 018h,01eh,01dh,07ah	; 7f69
	defb 012h,017h,024h,07ah	; 7f6d
	defb 01dh,018h,01dh,00ah,015h,07ah	; 7f71
	defb 00bh,00eh,01ch,01dh,024h,01ch,00ch,018h,01bh,00eh,07ah	; 7f77  ....$.....z

; ----------------------------------------------------------------------
; DATOS letras_tarjeta: Los nueve caracteres de "Hole" y "Par" de la tarjeta,
;   0xF0-0xF8
;   0x7f82..0x7fca  (72 bytes)
DATA_letras_tarjeta:
	defb 044h,044h,044h,07dh,045h,045h,044h,000h	; 7f82  DDD}EED.
	defb 018h,008h,0c9h,02ah,02bh,02ah,0c9h,000h	; 7f8a  ...*+*..
	defb 000h,000h,080h,040h,0c0h,000h,080h,000h	; 7f92  ...@....
	defb 038h,024h,022h,022h,022h,024h,038h,000h	; 7f9a  8$"""$8.
	defb 000h,000h,08eh,010h,08ch,082h,05ch,000h	; 7fa2  ......\.
	defb 000h,000h,040h,0e0h,040h,040h,024h,000h	; 7faa  ..@.@@$.
	defb 007h,004h,004h,007h,004h,004h,004h,000h	; 7fb2  ........
	defb 080h,040h,05ch,082h,00eh,012h,01eh,000h	; 7fba  .@\.....
	defb 000h,000h,0a0h,0d0h,080h,080h,080h,000h	; 7fc2  ........

; ======================================================================
; CODIGO 0x7fca..0x7ff4  (42 bytes)
; ======================================================================


suma_golpes:		; La suma de B casillas de la tarjeta; las 0xFF no cuentan
	xor a			;7fca
suma_casilla:		; Una
	push af			;7fcb
	ld a,(hl)			;7fcc
	cp 0ffh		;7fcd   ; sin jugar
	jr z,suma_sigue		;7fcf
	pop af			;7fd1
	add a,(hl)			;7fd2   ; a la suma
	push af			;7fd3
suma_sigue:		; La siguiente
	pop af			;7fd4
	inc hl			;7fd5
	djnz suma_casilla		;7fd6
	ret			;7fd8
tarjeta_letra:		; El caracter A en la casilla HL, en el color de su columna
	push af			;7fd9
	ld a,l			;7fda   ; la columna, modulo 16
	and 00fh		;7fdb
	cp 009h		;7fdd   ; las ocho primeras, tal cual
	jr c,letra_verde		;7fdf
	cp 00ch		;7fe1   ; de la 9 a la 11: el jugador 1, en blanco
	jr c,letra_blanca		;7fe3
	pop af			;7fe5
	add a,060h		;7fe6   ; de la 12 en adelante: el jugador 2, en rojo
	jr letra_pinta		;7fe8
letra_blanca:		; Las blancas, 48 caracteres mas alla
	pop af			;7fea
	add a,030h		;7feb
	jr letra_pinta		;7fed
letra_verde:		; Las verdes
	pop af			;7fef
letra_pinta:		; A la pantalla
	call 0004dh		;7ff0   ; BIOS WRTVRM - Writes data in VRAM
	ret			;7ff3

; ----------------------------------------------------------------------
; DATOS relleno: 12 bytes a 0xFF: es lo que quedaba libre
;   0x7ff4..0x8000  (12 bytes)
DATA_relleno:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7ff4  ............
