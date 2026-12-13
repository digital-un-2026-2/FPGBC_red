# UART 8N1 del cable Link en Verilog

Fecha: 2026-12-13.

Este documento describe la implementación de UART que se usa en la imagen Pong final (`pong_1vs1_uartlink.fs`) para comunicar dos FPGBC por el puerto Link. No usa SC: las dos consolas envían y reciben a la vez. El transporte es byte a byte, 8N1 a 38400 baudios.

## Por qué UART

LINK32 necesita SC y un traductor con dos roles; el ensayo con SC tenía problemas físicos sin causa determinada. La UART usa solo los hilos de datos, GND y el reloj local, así que elimina la generación y detección de SC. El protocolo de paquetes de Pong se mantiene en el firmware: el FPGA solo transporta bytes.

## Archivos

| Archivo | Función |
|---|---|
| `uart_link/rtl/uart_top.v` | Top: une TX/RX, FSM, contadores de bit, desplazamiento y errores. |
| `uart_link/rtl/fsm_tx.v` | Máquina de envío; cambia en la subida de reloj. |
| `uart_link/rtl/fsm_rx.v` | Máquina de recepción; cambia en la subida de reloj. |
| `uart_link/rtl/gen_baud.v` | Genera `fin_bit` y `medio_bit` con `DIV`. |
| `uart_link/rtl/contador_bits.v` | `bit_count[3:0]` y `ultimo` (== 8). |
| `uart_link/rtl/shift_tx.v` | Registro de desplazamiento de TX; carga o `q >> 1` con MSB=1. |
| `uart_link/rtl/shift_rx.v` | Registro de desplazamiento de RX; `q = (q >> 1) | (linea << 7)`. |
| `uart_link/rtl/salida_tx.v` | Forma la línea: inicio 0, datos, fin 1. |
| `uart_link/rtl/sincronizador.v` | Doble flip-flop para RX. |
| `uart_link/rtl/reg_error.v` | Ensambla `desborde` y `error_trama`. |
| `uart_link/sim/tb_uart.v` | Banco de 256 bytes, dos relojes y variantes. |
| `uart_link/Makefile` | `sim`, `ondas`, `synth`, `post`. |
| `gateware/cores/link32_litex.py` | Adaptador CSR; `UartVerilog` añade los `.v` y conecta colas/pines. |
| `rtl/link32_top.v` | LINK32 clásico con parámetro `FILTRO`. |
| `rtl/filtro_sc.v` | Antirrebote de SC/datos para LINK32. |

## Contrato de `uart_top`

Puerto:

- `clk`, `rst` (activo alto).
- `rx`, `tx` (nivel; reposo 1).
- `tx_data[7:0]`, `tx_valid`, `tx_ready`: `tx_ready` dura un ciclo cuando se toma `tx_data`.
- `rx_data[7:0]`, `rx_valid`, `rx_ready`: `rx_valid` dura un ciclo por byte; `rx_ready` acepta el byte.
- `desborde`: RX recibió un byte y `rx_ready` estaba en 0; queda en 1 hasta reset.
- `error_trama`: trama sin bit de fin válido; queda en 1 hasta reset.

Parámetros:

- `DIV = 1042` para 40 MHz y 38400 baudios (`40e6/38400 = 1041.67`, redondeado).

Regla de flancos:

- `fsm_tx`/`fsm_rx` y sus salidas Moore cambian en `posedge clk`.
- Datapath (`gen_baud`, `contador_bits`, `shift_tx`, `shift_rx`, `salida_tx`, `sincronizador`, `reg_error`) trabaja en `negedge clk`.
- El banco `tb_uart.v` verifica esa regla con `vigilar`; si una señal de datapath cambia en subida, falla.

## Integración LiteX

`Link32Host` en `gateware/cores/link32_litex.py` sigue exponiendo CSR:

- `tx_data` (CSRStorage 32), `rx_data` (CSRStatus 32), `status` (4 bits), `cmd` (2 bits).
- `role` (CSRStorage 2, reset 0): `0=alta impedancia`, `1=HOST`, `2=GUEST`.
- `diag_rate` y `diag_level` para diagnóstico.

`Link32Host` usa la UART por defecto, a 38400 baudios. Instancia `UartVerilog`, que añade `uart_link/rtl/*.v` y crea `uart_top` con `p_DIV=round(sys_clk_freq/baud)`. `modo="link32"` selecciona el protocolo anterior (`link32_top`).

En modo UART, `sc.o`/`sc.oe` quedan en 0 y `so.oe` se habilita con `grant != 0`. El reset de la UART se activa con `ResetSignal() | role_control.reset`; al cambiar de rol se reinician la UART y las colas. Las colas `Link32Queue` tienen profundidad 64 y son las que conmutan CSR y UART; la UART en sí no tiene FIFO interno.

Ver en el [README](../README.md) cómo instanciarlo en `FPGBC_digital_UN`.

## Pruebas

```sh
make uart_sim      # 256 bytes en cada sentido, dos relojes, +/-2%
make uart_synth    # síntesis Gowin y cuenta de recursos
make uart_post     # simulación sobre el netlist sintetizado
```

Resultado del banco (0.98 y 1.02 de desvío):

```
1. 256 bytes en cada sentido a la vez: A=256 B=256 forma=256
2. pico corto ignorado
3. byte de emisor ideal recibido
4. trama mala descartada y recuperacion
5. desborde avisado
6. reset correcto
PASA
```

El banco también comprueba la forma de onda 8N1 con un emisor ideal, la regla de flancos y la recuperación después de una trama mala.

## Cable y roles

- TX de la placa: pin 27 de la FPGA (`serial_out`), contacto 3 del conector.
- RX de la placa: pin 28 de la FPGA (`serial_in`), contacto 2.
- GND: contacto 6.
- No unir VCC (contacto 1) entre placas. SC (contacto 5) no se usa. OE (pin 29 de la FPGA) es local.
- Cualquier `role` distinto de 0 enciende la UART. HOST y GUEST solo importan en el modo `link32`.
- No unir VCC entre placas alimentadas por separado; sí GND.

## Limitaciones

- La UART es 8N1 fijo; no soporta otros baudios ni formatos sin cambiar `DIV`/parámetros.
- El RX no tiene FIFO propio: si el firmware no consume y la cola CSR está llena, se asienta `desborde`.
- `error_trama` queda en 1 hasta reset; no se borra por byte.
- La imagen final no usa sonido ni el protocolo LINK32/SC; el Pong debe ejecutarse en el modo 1 VS 1 y cable.

## Diagrama

`diagramas/UART_Diagrama.drawio` y `UART_Diagrama.drawio.png`. Ver [UART_Repaso_2026-12-13](UART_Repaso_2026-12-13.md) para la correspondencia con el RTL.
