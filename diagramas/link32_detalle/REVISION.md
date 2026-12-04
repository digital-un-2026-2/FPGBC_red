# Revisión de Pong por cable

**El diagrama corresponde a `pongv2`, no a `pong`.** En `pong`, J1 lee botones y la segunda raqueta la mueve `move_cpu()` (`pong/game.c:433-460`). En `pongv2`, IA, dos jugadores locales y cable son rutas distintas (`pongv2/game.c:894-927`). Las referencias `pong*/` parten de `/home/felipe-zorro/semestre_8/digital2/FPGBC_juego`; los `.drawio` originales, de `FPGBC_red`.

**Versión local.** Juego: `main`, HEAD `5cf87f796162320074bfd88df5500e94bf2ed9af`. En ese commit solo se definen H/I/S (`git show HEAD:pongv2/link.h`, líneas 24–33). El árbol auditado modifica `pongv2/{Makefile,README.md,game.c,link.c,link.h}` y tiene `pongv2/tests/` sin seguimiento: **CREAR/UNIRSE no es una prestación de ese HEAD**. El diagrama describe esas fuentes locales. Red: `main`, HEAD `fc22fc6fb630bedebbd6d8875fc37a6d8ae69c8c`, limpio al comenzar; no se consultó el remoto.

## Qué se corrigió

`Puerto_link_estilo_div.drawio:8-32` resume bien los roles, pero dedica el resto de la hoja a la FSM de SC y a la ruta física (`Puerto_link_estilo_div.drawio:133-145`, `Puerto_link_estilo_div.drawio:339-382`). `Puerto_link_Pong.drawio:17-31` vincula J1 con el creador; eso vale en sala explícita, no en AUTO. Su secuencia por cuadro (`Puerto_link_Pong.drawio:144-175`) puede leerse como un intercambio bloqueante; sus CSR y cambios de pines son una **propuesta**, no llamadas del juego (`Puerto_link_Pong.drawio:337-352`). `juego.drawio` conserva la disposición del primer original, separa los dos bucles locales y muestra mensajes de sala —no estados de RTL— en los círculos.

## Qué se transmite

Todos los tamaños incluyen `0x5A | tipo | datos | suma8(tipo + datos)`. No hay longitud en el cable: depende del tipo. El receptor descarta una suma incorrecta (`pongv2/link.h:24-41`, `pongv2/link.c:15-24`, `pongv2/link.c:32-81`). C = creador; V = visitante.

| Mensaje y dirección | Bytes totales | Cuándo |
|---|---:|---|
| H · ambos, solo AUTO | 5 | ID de 16 bits cada 8 cuadros de espera. ID mayor → J1, menor → J2; si empatan se genera otro. S recibido también permite asumir J2; I, J1. |
| O · C → V | 7 | ID de intento de C (32 bits); anuncio cada 8 cuadros o al renovar oferta. |
| J / K · V → C | 11 | JOIN al ver una oferta nueva; READY al aceptar la pareja de IDs. Se repite el mensaje de la fase pendiente cada 8 cuadros. |
| A / G · C → V | 11 | ACCEPT responde a JOIN; GO responde a READY. C inicia J1 al enviar GO; V inicia J2 al recibir el GO correspondiente. C ya en juego responde otra vez a READY de esa sala. |
| X · cualquiera, condicionado | 11 | SELECT durante la espera envía CANCEL solo si dispone de IDs aplicables; vuelve al menú de cable. |
| I · J2 → J1 | 5 | Cada actualización de J2, aun sin cambio: secuencia y máscara de botones. J1 drena la cola y conserva la última máscara. |
| S · J1 → J2 | 13 | Una vez al final de cada actualización normal de partida, incluso en pausa. Datos: estado, Y de ambas raquetas, X/Y de bola desplazadas +32, dos puntajes, efectos, secuencia y un byte reservado en cero. Al volver al título, J1 envía **dos** S(ST_TITLE). |

Sala: los mensajes distintos de O llevan los dos IDs de intento en big-endian (`pongv2/game.c:616-651`, `pongv2/game.c:720-792`, `pongv2/game.c:802-814`). Partida y excepciones: `pongv2/game.c:693-717`, `pongv2/game.c:798-819`, `pongv2/game.c:823-871`, `pongv2/game.c:935-978`.

**Cadencia y contadores.** `frame_count` es local y avanza una vez por `game_update`; a 60 cuadros/s nominales, cada 8 cuadros son 7,5 envíos/s, no 8 Hz exactos. En juego normal son ≈60 I/s y ≈60 S/s en sentidos opuestos, no un turno de petición/respuesta. No son tasas medidas: PC apunta a 60 FPS; la consola espera VBlank o usa una demora aproximada (`pongv2/main.c:5-12`, `pongv2/game.c:885-904`, `pongv2/hal_pc.c:49-55`, `pongv2/hal_fpgbc.c:261-278`). `seq_tx` es local, de 8 bits: empieza en 0 por partida, avanza al enviar I o S y vuelve a 0 tras 255. El receptor no usa esa secuencia como ACK, filtro de duplicados ni contador de entregas. `sin_datos` vuelve a cero por I en J1 o S en J2; **el cuadro 121** sin ese tipo activa `ST_LOST` (≈2 s nominales). READY no sustituye a I (`pongv2/game.c:60-63`, `pongv2/game.c:150-156`, `pongv2/game.c:683-707`, `pongv2/game.c:802-819`, `pongv2/game.c:823-869`).

**Transporte y alcance de la validación.** El HAL de consola escribe bytes con `uart_write` y drena RX en un anillo de 256 posiciones que descarta el byte si está lleno (`pongv2/hal_fpgbc.c:126-153`). En PC se acumulan bytes y se envían por UDP al cerrar el cuadro, no un datagrama por paquete (`pongv2/link_pc.c:108-131`, `pongv2/hal_pc.c:149-161`). Ninguno de esos caminos concede SC ni empaqueta en palabras de 32 bits. Los roles J1/J2 deciden quién simula; no deciden quién maneja un pin de reloj.

Validación: `make test` en una copia temporal del árbol de `pongv2` pasó los nueve escenarios de `pongv2/tests/rooms.mk:6-13`. El banco usa dos instancias del juego con colas en memoria (`pongv2/tests/rooms.c:7-34`): no verifica UDP real, UART física, contactos del cable ni partida entre placas. Se comprobó que `juego.drawio` contiene una hoja editable con 64 vértices y 35 aristas, sin identificadores repetidos ni referencias rotas, y que draw.io Desktop lo exporta a PNG. Los SHA-256 de ambos `.drawio` originales coincidieron antes y después.
