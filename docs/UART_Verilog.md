# UART 8N1 del cable Link en Verilog

Fecha: 2026-12-13. Rama: `feat/uart-link32`.

Este documento describe la implementación de UART que se usa en la imagen Pong final (`pong_1vs1_uartlink.fs`) para comunicar dos FPGBC por el puerto Link. No usa SC: el HOST habilita la salida de datos y el GUEST recibe. El transporte es byte a byte, 8N1 a 38400 baudios.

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
- `HALF = DIV/2`; `TIMER_W = 11/12`.

Regla de flancos:

- `fsm_tx`/`fsm_rx` y sus salidas Moore cambian en `posedge clk`.
- Datapath (`gen_baud`, `contador_bits`, `shift_tx`, `shift_rx`, `salida_tx`, `sincronizador`, `reg_error`) trabaja en `negedge clk`.
- El banco `tb_uart.v` verifica esa regla con `vigilar`; si una señal de datapath cambia en subida, falla.

## Integración LiteX

`Link32Host` en `gateware/cores/link32_litex.py` sigue exponiendo CSR:

- `tx_data` (CSRStorage 32), `rx_data` (CSRStatus 32), `status` (4 bits), `cmd` (2 bits).
- `role` (CSRStorage 2, reset 0): `0=alta impedancia`, `1=HOST`, `2=GUEST`.
- `diag_rate` y `diag_level` para diagnóstico.

Con `LINK_ASYNC=1`:

- `LINK_VERILOG=1`: se instancia `UartVerilog`, que añade `uart_link/rtl/*.v` con `platform.add_source` y crea `uart_top` con `p_DIV=round(sys_clk_freq/baud)`.
- `LINK_VERILOG` no definido: se usa `AsyncByteLink` (UART de LiteX) para comparar.
- `LINK_ASYNC` no definido: se usa `link32_top` clásico.

En modo UART, `sc.o`/`sc.oe` quedan en 0 y `so.oe` se habilita con `grant != 0`. El reset de la UART se activa con `ResetSignal() | role_control.reset`; al cambiar de rol se reinician la UART y las colas. Las colas `Link32Queue` tienen profundidad 64 y son las que conmutan CSR y UART; la UART en sí no tiene FIFO interno.

Para compilar el SoC con esta rama:

```sh
export LINK_ASYNC=1 LINK_VERILOG=1 LINK_BAUD=38400
# luego el comando de build habitual de FPGBC_digital_UN
```

## Pruebas

```sh
make uart_sim      # 256 bytes en cada sentido, dos relojes, +/-2%
make uart_synth    # síntesis Gowin y cuenta de recursos
make uart_post     # simulación sobre el netlist sintetizado
```

Resultado del banco en esta rama (0.98 y 1.02 de desvío):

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

- TX de la placa: pin 27 (`serial_out`).
- RX de la placa: pin 28 (`serial_in`).
- GND: pin 6.
- No conectar SC (pin 5), VCC (pin 1) ni OE (pin 29) entre placas. OE es local.
- Un HOST y un GUEST; el firmware escribe `role` según el menú (`CREAR SALA` / `UNIRSE`).
- No unir VCC entre placas alimentadas por separado; sí GND.

## Limitaciones

- La UART es 8N1 fijo; no soporta otros baudios ni formatos sin cambiar `DIV`/parámetros.
- El RX no tiene FIFO propio: si el firmware no consume y la cola CSR está llena, se asienta `desborde`.
- `error_trama` queda en 1 hasta reset; no se borra por byte.
- La imagen final no usa sonido ni el protocolo LINK32/SC; el Pong debe ejecutarse en el modo 1 VS 1 y cable.

## Diagrama

El flujo y los datapath están en `diagramas/UART_diagrama.drawio` y las capturas en `UART_1_flujo.png` a `UART_4_estados.png`. El diagrama anota `q >> 1` con MSB=1 y `bit_count`; el RTL usa exactamente `q <= {1'b1, q[7:1]}` en TX y `q <= {linea, q[7:1]}` en RX, y `bit_count[3]` como `ultimo`. Ver [UART_Repaso_2026-12-13](UART_Repaso_2026-12-13.md) para la correspondencia completa y la evidencia.