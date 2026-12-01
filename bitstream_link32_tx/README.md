# FPGBC link32 TX: emisor de diagnóstico, sin CPU

`build/link32_tx.fs` es una imagen Gowin enrutada y empaquetada. No se accedió a ninguna placa, programador ni puerto. No es firmware del juego ni prueba de recepción. Todo el trabajo se limita a esta carpeta. Desde aquí: `bash build.sh` reproduce simulación, síntesis, ruta y pack; `sha256sum -c build/SHA256SUMS` verifica el conjunto. `DIV_BITS=9 bash build.sh` recompila a mitad de velocidad y sustituye los resultados locales. `CAD_BIN` permite indicar otro binario/directorio de herramientas (debe ser el directorio bin). No hay comandos de carga en el script.

## Señal esperada

HOST fijo (`grant=01`), sin negociación. El productor RTL usa `tx_valid && tx_ready` para encolar diez copias de `0x12345678` por arranque/reset. No hay CPU, CSR, UART, pantalla, cartel de estado, eco ni confirmación. No usa pin de entrada de datos; entrada lógica 0. Tras la décima palabra, HOST continúa generando encuestas completas: un bit de presencia 0 significa ignorar los 32 bits siguientes aunque repitan el último dato. Una nueva secuencia requiere reset. No es protocolo Game Boy nativo.

Fuentes de solo lectura: `../FPGBC_red/Comunicacion_Serial/integracion_sala/sala_transport.v` se copió sin cambios; `rtl/serial_endpoint.v` es el único módulo serial_endpoint extraído de `../FPGBC_red/Comunicacion_Serial/comunicacion_serial.v` sin el banco de pruebas adjunto. Coincide byte por byte con `../mapa_soc_link32/build/link32/serial_endpoint.v`.

Con oscilador supuesto de 40 MHz, DIV_BITS=8 divide por 256: un tick core dura 6,4 µs. Todos los contadores y sincronizadores originales usan ese reloj. SC bajo en reposo, datos muestreados en flanco de bajada (presencia, después 32 bits MSB primero). HALF=24 ticks=153,6 µs; frecuencia dentro de la ráfaga 3,255208 kHz; QUAL=64 ticks=409,6 µs, mayor que medio pulso y menor que PAUSE=192 ticks=1,2288 ms. Desde primera subida a última bajada: 9,984 ms; de comienzo a comienzo: 11,2128 ms. Al cambiar DIV_BITS, los tres tiempos cambian en la misma proporción. Un receptor independiente debe distinguir pausas de semiperíodos a esta velocidad: el QUAL original a 40 MHz sin dividir no sirve. El ajuste se hace al compilar, no en ejecución.

## Asignación y supuestos eléctricos

Fuente primaria local: `../../FPGBC_digital_UN/soc/FPGBC_unal_platform.py` y `../../FPGBC_digital_UN/docs/identified_pins/gowin_ar_lv18e144pc.csv`. Son **pines del encapsulado**, no números de contacto del cable.

| Pin | Uso | Restricción |
|---|---|---|
| 11 | reloj de entrada 40 MHz | LVCMOS33 |
| 120 | botón de volumen usado como reset activo bajo | LVCMOS25, pull-up de la plataforma actual; el CST generado antiguo indicaba LVCMOS33 |
| 27 | salida serial desde la FPGA | LVCMOS33, tristate durante reset |
| 28 | entrada serial según plataforma; no usada | sin puerto, sin driver de usuario |
| 30 | salida SC | LVCMOS33, tristate durante reset |
| 29 | OE activo alto del traductor de SC | LVCMOS33, bajo durante reset, alto durante toda la sesión, incluso las pausas |

`../explicacion_detallada_conexiones.md` e inventario `../../FPGBC_digital_UN/docs/identified_pins/chips.md` identifican TT5 como TXS0101: OE habilita el canal, no elige dirección. El dibujo emplea etiquetas de conector SO/SI que no coinciden con las direcciones de la plataforma si se leen desde el otro extremo. Esta imagen usa **27** para transmitir; no afirma que ese número sea un contacto concreto del cable. No se comprobaron continuidad, cruces, orientación, versión de placa, tensiones de banco/alimentación, resistencia serie, pull-down de OE, GND común ni compatibilidad del receptor. Tampoco se ha garantizado el estado de los pads antes de configurar. El diseño usa inicialización del divisor y del registro de liberación; reset externo asíncrono y liberación tras ocho flancos del core. No se verificó físicamente el arranque; el botón no se filtra contra rebote. Sólo se supone un receptor pasivo de alta impedancia en SO y SC, no otro host. No vincular alimentaciones ni aplicar 5 V a un GPIO. Los recursos de placa no enumerados no están implementados.

## Evidencias y límites

- `build/sim_8.log` (divisor del bitstream) y `build/sim_2.log` (otra velocidad): scoreboard en pads del top, sin acceder a señales internas. Comprueba aislamiento en reset, 33 flancos por trama, duración de pulsos/pausas, 10 valores presentes en orden y 3 encuestas vacías. Simulación RTL ideal, no post-route ni captura física.
- `build/route.log`, `build/timing.json`, `build/routed.json`: nextpnr-himbaechel, seed 1, dispositivo GW2AR-LV18EQ144PC8/I7. Se seleccionó el modelo `GW2A-18C` usado en `../mapa_soc_link32/build/link32/gateware/build_FPGBC_unal_platform.sh` para ruta y pack; no se necesitan recursos SiP/PSRAM del modelo extendido GW2AR-18C. Objetivo conservador general de 40 MHz, sin `--timing-allow-fail`. Resultados post-ruta: clk40 607,53 MHz; core dividido 607,53 MHz; reloj interno del endpoint 564,97 MHz. Son estimaciones por dominio, no frecuencias operativas. No se impusieron restricciones externas de cable/receptor, fases de relojes generados ni un presupuesto de setup/hold de placa.
- Yosys reporta 0 problemas y advierte soporte limitado de tristate. En el netlist enrutado `so_TBUF_O` y `sc_TBUF_O` son dos TBUF físicos separados; OE usa OBUF. `build/pack.log`: gowin_pack completó; las advertencias sobre bibliotecas opcionales sólo indican rendimiento. Un archivo `.fs` válido para el empaquetador no prueba el estado eléctrico ni la entrega a otro dispositivo.
