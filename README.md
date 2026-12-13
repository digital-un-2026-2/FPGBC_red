# FPGBC_red

Periférico del puerto Link de la FPGBC. Une dos consolas con una **UART 8N1 a 38400 baudios escrita en Verilog**. Con ella se jugó Pong 1 VS 1 completo entre dos FPGBC.

| Carpeta | Contenido |
|---|---|
| `rtl/`, `sim/`, `Makefile` | **La UART**: módulos, banco de pruebas y comandos |
| [`gateware/cores/link32_litex.py`](gateware/cores/link32_litex.py) | Conecta la UART al SoC LiteX: colas, registros CSR y pines |
| [`firmware/`](firmware/) | Biblioteca en C para enviar y recibir bytes |
| [`diagramas/`](diagramas/) | [Flujo, caja negra, datapath y estados](diagramas/UART_Diagrama.drawio) ([PNG](diagramas/UART_Diagrama.drawio.png)) |
| [`docs/`](docs/) | [Descripción de la UART](docs/UART_Verilog.md), [Pong 1 VS 1](docs/PONG_1VS1_2026-12-13.md) y ensayos |

## Cómo funciona

- Las dos consolas **envían y reciben a la vez**, cada una con su propio reloj. No se usa SC.
- `DIV = 1042` con reloj de 40 MHz.
- Las máquinas de estados (`fsm_tx`, `fsm_rx`) cambian en la subida de `clk`; el datapath trabaja en la bajada.

| Señal | Pin FPGA | Contacto del conector |
|---|---|---|
| `serial_out` (tx) | 27 | 3 |
| `serial_in` (rx) | 28 | 2 |
| GND | - | 6 |

El cable cruza los datos: 2-3, 3-2 y 6-6. No unir VCC entre las placas.

## Probar la UART

```sh
make sim     # 256 bytes en cada sentido, relojes con ±2 %, ruido, trama mala, desborde y reset
make synth   # síntesis para Gowin (requiere yosys)
make post    # la misma simulación sobre las compuertas sintetizadas
```

Deben terminar en `PASA`. `make sim` tarda cerca de medio minuto y `make post` más de uno, sin mostrar avance: no está colgado.

## Usarla en FPGBC_digital_UN

Con este repositorio en `soc/FPGBC_red`, en `soc/FPGBC_unal_target.py`:

```python
from FPGBC_red.gateware.cores.link32_litex import Link32Host

self.link32 = Link32Host(platform, platform.request("GB_Link"), sys_clk_freq)
```

El atributo debe llamarse `link32`, porque el firmware usa los registros `CSR_LINK32_*`.

**Los pines 27 y 28 ya los usa la UART de LiteX** (`uart_pads`, la de `litex_term`). No pueden compartirlos: hay que darle a esa UART pines internos (`tx = Signal()`, `rx = Constant(1)`). Mientras tanto no se podrá cargar programas con `litex_term` por el puerto Link.

| Registro | Uso |
|---|---|
| `role` | 0 = apagado (al arrancar), 1 o 2 = encendido |
| `tx_data`, `rx_data` | Byte en los 8 bits bajos |
| `cmd` | bit 0 = enviar, bit 1 = sacar el byte recibido |
| `status` | bit 0 = hay espacio para enviar, 1 = hay byte, 2 = desborde, 3 = trama mala |
| `diag_rate`, `diag_level` | Pulsos por segundo y nivel de SC y de datos |


