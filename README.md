# FPGBC_red

Periférico de comunicación del puerto Link de la FPGBC para el proyecto de Diseño Digital 2. La versión final usa una **UART 8N1 a 38400 baudios escrita en Verilog** para intercambiar bytes entre dos consolas. La [ficha de entrega](docs/PONG_1VS1_2026-12-13.md) documenta una partida completa de Pong 1 VS 1 entre dos FPGBC, reportada por el equipo; la partida no cuenta aquí con una captura instrumental del tráfico UART.

## Equipo

- Nelcy Julieth Reyes Sanchez
- Jose Daniel Guevara Suarez
- David Felipe Zorro Pulido

Este repositorio entrega el **componente de red** (RTL, adaptador LiteX, firmware, simulación y documentación). El SoC completo, el procesador, el juego y los demás componentes se integran en `FPGBC_digital_UN`. DMA, LiteScope y el estudio de instrucciones de femtoRV32 no están documentados aquí; deben verificarse por separado en la entrega general del curso.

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
- El adaptador `Link32Host` conecta el RTL al SoC mediante colas TX/RX de 64 bytes y registros CSR; el driver `firmware/uart_link.c` envía y recibe bytes.
- Pong arma paquetes `0x5A | tipo | datos | suma`, donde `suma` es la suma de tipo y datos módulo 256. Los tipos son `H` (saludo, 2 bytes), `I` (botones, 2 bytes) y `S` (estado, 10 bytes). Esta capa está en [`link.c`](https://github.com/digital-un-2026-2/FPGBC_juego/blob/e18c3204f7f1ac5002805359f3fbf4dd36efe992/Juegos/Pong/src/link.c) y [`link.h`](https://github.com/digital-un-2026-2/FPGBC_juego/blob/e18c3204f7f1ac5002805359f3fbf4dd36efe992/Juegos/Pong/include/link.h) del repositorio del juego, no en la UART.

| Señal | Pin FPGA | Contacto del conector |
|---|---|---|
| `serial_out` (tx) | 27 | 3 |
| `serial_in` (rx) | 28 | 2 |
| GND | - | 6 |

El cable cruza los datos: 2-3, 3-2 y 6-6. No unir VCC entre las placas. Estos números de pin son del **chip FPGA**; los números de contacto son del **conector Link**. Ver también [cableado del ensayo anterior con ESP32](docs/conexiones.md): ese montaje usaba SC y no es el mismo que el enlace UART final.

## Probar la UART

```sh
make sim     # 256 bytes en cada sentido, relojes con ±2 %, ruido, trama mala, desborde y reset
make synth   # síntesis para Gowin (requiere yosys)
make post    # la misma simulación sobre las compuertas sintetizadas
```

`make sim` y `make post` deben terminar en `PASA`; `make synth` termina sin errores y muestra el recuento de recursos, pero no imprime `PASA`. Estas pruebas verifican el RTL y el netlist, **no** una transferencia física entre placas. `make sim` tarda cerca de medio minuto y `make post` más de uno sin mostrar avance.

## Usarla en FPGBC_digital_UN

El repositorio general incorpora este componente como submódulo en `soc/FPGBC_red`. Para habilitarlo se construye el SoC con `--link`; sin esa opción, los pines permanecen asignados a la UART de desarrollo de LiteX. La integración existente en `soc/FPGBC_unal_target.py` utiliza:

```python
from FPGBC_red.gateware.cores.link32_litex import Link32Host

self.link32 = Link32Host(platform, platform.request("GB_Link"), sys_clk_freq)
```

El atributo debe llamarse `link32`, porque el firmware usa los registros `CSR_LINK32_*`.

**Los pines 27 y 28 también los usa la UART de LiteX** (`uart_pads`, para `litex_term`) cuando se construye sin `--link`. Con `--link` no pueden compartirse: el SoC conecta la UART de LiteX a señales internas (`tx = Signal()`, `rx = Constant(1)`) y entrega los pines físicos a este periférico. En esa configuración no se pueden cargar programas con `litex_term` por el puerto Link. Ver la [guía de integración en el SoC principal](https://github.com/digital-un-2026-2/FPGBC_digital_UN/blob/main/docs/red.md).

| Registro | Uso |
|---|---|
| `role` | 0 = apagado (al arrancar), 1 o 2 = encendido |
| `tx_data`, `rx_data` | Byte en los 8 bits bajos |
| `cmd` | bit 0 = enviar, bit 1 = sacar el byte recibido |
| `status` | bit 0 = hay espacio para enviar, 1 = hay byte, 2 = desborde, 3 = trama mala |
| `diag_rate`, `diag_level` | Pulsos por segundo y nivel de SC y de datos |

## Evidencia y límites de la entrega

| Requisito de la interfaz de red | Evidencia en este repositorio |
|---|---|
| Interfaz física y bloque LiteX | Pines y cable arriba; [`gateware/cores/link32_litex.py`](gateware/cores/link32_litex.py) |
| Bus del SoC y mapa CSR | Integración `Link32Host` y tabla de registros arriba; [guía del SoC principal](https://github.com/digital-un-2026-2/FPGBC_digital_UN/blob/main/docs/red.md) |
| Formato de datos y función en el juego | Bytes UART 8N1; el protocolo de paquetes Pong está en el repositorio del juego; [driver](firmware/README.md) y [ficha de Pong](docs/PONG_1VS1_2026-12-13.md) |
| Simulación reproducible | `make sim` y `make post`, banco [`sim/tb_uart.v`](sim/tb_uart.v); síntesis con `make synth` |
| Prueba en hardware | [Ficha de carga SRAM y partida reportada](docs/PONG_1VS1_2026-12-13.md); no se conserva aquí una traza instrumental de UART entre dos placas |

Antes de UART se diseñó y probó LINK32 síncrono con una ESP32. El [registro de eco 10/10](docs/eco_modular_10de10.log) prueba ese montaje, **no** la UART final ni una partida entre dos FPGBC. La [justificación del rediseño](docs/UART_Verilog.md) indica que los problemas físicos con SC no quedaron diagnosticados hasta una causa única. La evolución se conserva en los [commits](https://github.com/digital-un-2026-2/FPGBC_red/commits/main/) y en los issues históricos del repositorio.


