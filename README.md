# FPGBC_red

LINK32 intercambia palabras de 32 bits entre dos equipos por el puerto Link. El HOST genera SC; cada trama lleva un bit de presencia y 32 bits, primero el más significativo. Presencia cero significa «sin palabra»; una palabra de valor cero sí es válida.

- [Diagrama editable: flujo, caja negra, datapath y estados](diagramas/Link32_modular_01_flujo.drawio)
- [Periférico sintetizable: link32_top](rtl/link32_top.v)
- [Conexiones, traductor de nivel y prueba física](docs/conexiones.md)

## UART del cable (8N1/38400)

El mismo puerto Link puede transportar bytes por UART en vez de usar el protocolo LINK32. La implementación está en `uart_link/rtl/` y se conecta al SoC desde `gateware/cores/link32_litex.py` (`UartVerilog`). No usa SC: el HOST solo habilita la salida de datos y el GUEST recibe.

- 8N1 a 38400 baudios; `DIV=1042` con reloj de 40 MHz.
- TX: pin 27 (`serial_out`); RX: pin 28 (`serial_in`); GND: pin 6. No se conecta SC ni VCC entre placas.
- Las máquinas de estados (`fsm_tx`, `fsm_rx`) cambian en la subida de reloj; el datapath trabaja en la bajada.
- `uart_top` expone `tx_ready` (un ciclo) y `rx_valid` (un ciclo por byte); `link32_litex.py` los conecta a las colas CSR.
- Los errores quedan en `desborde` (RX sin consumir) y `error_trama` (trama mala); se propagan a `overflow`/`frame_loss`.
- El rol (`HOST`/`GUEST`) lo fija el firmware por CSR (`role`, `0=alta impedancia`, `1=HOST`, `2=GUEST`); el adapter lo usa para habilitar `so.oe` y el reset de la UART.

Pruebas: `make uart_sim` (256 bytes en cada sentido, desvio ±2%, pico corto, trama mala, desborde y reset) y `make uart_synth` / `make uart_post` para Gowin y post-sintesis. El banco está en `uart_link/sim/tb_uart.v`.

## Estructura

- `rtl/` — LINK32 modular (`link32_top.v` y submodulos). `link32_top.v` ahora tiene `FILTRO` y usa `filtro_sc.v` antirrebote para SC y datos.
- `uart_link/rtl/` — UART 8N1: `uart_top.v`, `fsm_tx.v`, `fsm_rx.v`, `gen_baud.v`, `contador_bits.v`, `shift_tx.v`, `shift_rx.v`, `salida_tx.v`, `sincronizador.v`, `reg_error.v`.
- `uart_link/sim/` — banco de 256 bytes con dos relojes y variante post-sintesis.
- `gateware/cores/link32_litex.py` — adaptador CSR: colas, control de rol, diagnóstico y selección entre LINK32, UART de LiteX y UART Verilog.
- `firmware/link32.c/.h` — biblioteca de host para el juego (byte por palabra LINK32).

## Simular y ver las ondas

Desde la raíz, con GNU Make, Icarus Verilog (`iverilog`, `vvp`) y GTKWave:

```sh
make test     # tres pruebas automáticas; no necesita pantalla
make sim      # FSM aislada; nombre ASCII del estado actual
make sim_per  # enlace completo entre HOST y GUEST
```

Los bancos y las dos vistas `.gtkw` están en `sim/`. Los VCD se generan en `build/`, no se versionan. Para abrir el enlace manualmente: `make ondas` y después `gtkwave build/link32.vcd sim/link32.gtkw`.

## Para integrar en FPGBC_digital_UN

Hay dos modos de transporte. Para el modo clásico de LINK32, compila sin `LINK_ASYNC` y `Link32Host` instancia `link32_top`. Para UART, compila con:

```sh
export LINK_ASYNC=1 LINK_VERILOG=1 LINK_BAUD=38400
```

En ese modo `UartVerilog` añade `uart_link/rtl/*.v`, usa las mismas colas CSR y conecta TX/RX a `pads.serial_out/serial_in`; `sc.o`/`sc.oe` quedan apagados y `grant` solo habilita `so.oe`. Si usas `LINK_ASYNC=1` sin `LINK_VERILOG=1`, el adaptador usa la UART de LiteX (`AsyncByteLink`). Si no usas `LINK_ASYNC`, usa el LINK32 clásico.

1. Añadir `rtl/*.v` y el directorio de inclusión `rtl/` para `estados.vh`. Instanciar `link32_top`, no el top de demostración `eco_modular`. No definir `BENCH` para síntesis. `link32_top` acepta `FILTRO`; `link32_litex.py` lo pasa como `scale` para aprovechar el antirrebote.
2. Conectar `clk_sys` y `rst` activo alto; mantener reset durante al menos una subida y una bajada. En LINK32, establecer `grant`: `2'b01` HOST, `2'b10` GUEST; cambiar bajo reset y solo un HOST por cable. En UART, escribir la CSR `role` (`0=alta impedancia`, `1=HOST`, `2=GUEST`) desde el firmware; el adapter genera el grant interno. En la compilación del SoC revisar tiempos de medio ciclo: la FSM decide en subida y el datapath escribe en bajada.
3. Adaptar los CSR al protocolo local. TX: presentar `tx_data[31:0]` y aceptar en bajada con `tx_valid && tx_ready`. RX: leer `rx_data` cuando `rx_valid`; leer no consume. Para consumir, dar `rx_ready` (POP). Si POP autoriza reemplazar un buzón lleno, mantenerlo desde la decisión en subida hasta la bajada de STORE. Exponer `overflow` y `frame_loss` para diagnóstico. `Link32Host` ya define `tx_data`, `rx_data`, `status`, `cmd`, `role`, `diag_rate` y `diag_level`; no hay que repetir la cola. En UART, `overflow` incluye el desborde de RX y `frame_loss` el error de trama.
4. En LINK32, conectar `sc_in`, `data_in`, `sc_out`, `data_out` y sus permisos locales `sc_oe`/`data_oe` a los pads, y comprobar que UART u otro módulo no esté conduciendo esos mismos pines. En UART no usar SC: `sc.o`/`sc.oe` quedan en cero; conectar TX=27, RX=28 y GND=6. Ajustar HALF/GAP/QUIET al reloj efectivo si usas LINK32: el banco de placa divide `clk40`, no alimenta el periférico directamente a 40 MHz.

**Verificado:** RTL modular de LINK32 como HOST frente a ESP32, diez ecos físicos en orden; UART simulada con `make uart_sim`/`uart_post` y síntesis OK; `make test` y `make synth` de LINK32 OK. La imagen Pong final con UART (`pong_1vs1_uartlink.fs`, CRC32 `0xA608E8D0`) está cargada en las dos placas y la partida 1VS1 quedó reportada como perfecta. `placa_eco/` conserva solo el top de prueba, restricciones, banco y constructor (`bash placa_eco/build.sh`; requiere OSS CAD Suite con soporte Gowin).