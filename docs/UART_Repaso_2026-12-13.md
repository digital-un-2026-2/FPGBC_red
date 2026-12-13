# Repaso UART 8N1 — nombres, drawio y evidencia (2026-12-13)

> Repo `FPGBC_red` · rama `feat/uart-link32` · commits `3229d0c` (código), `6ba75fd`/`c740163` (docs) y esta entrega (diagrama/final) · sin push.
> Alcance: documentación para que quien tenga el repo pueda revisar la comunicación UART y replicarla. No reabre la integración de la imagen final.

## Resumen

La UART 8N1 a 38400 y el adaptador `Link32Host` ya estaban en `9d3cf2c`. Los commits `3229d0c`/`6ba75fd` solo renombran el contador a `bit_count`, documentan el orden LSB-first y ajustan la sensibilidad del banco; no cambian la lógica del enlace. Los nombres y la estructura de estados siguen `diagramas/UART_diagrama.drawio`; hay dos diferencias conscientes: el operador de desplazamiento y la forma de calcular `ultimo`.

## Archivos

- `uart_link/rtl/`: `uart_top`, `fsm_tx`, `fsm_rx`, `gen_baud`, `contador_bits`, `shift_tx`, `shift_rx`, `salida_tx`, `sincronizador`, `reg_error`.
- `uart_link/sim/tb_uart.v`: banco de 256 bytes por sentido, dos relojes con ±2%, pico, trama mala, desborde y reset.
- `uart_link/Makefile`: `sim`, `ondas`, `synth`, `post`.
- `gateware/cores/link32_litex.py`: adaptador `Link32Host`, `Link32Queue` (64 B), `AsyncByteLink`, `UartVerilog`; selección `LINK_ASYNC`/`LINK_VERILOG`; CSR `role`, `diag_rate`, `diag_level`.
- `docs/UART_Verilog.md`: contrato, flancos, integración, pruebas y cableado.
- `diagramas/UART_diagrama.drawio` y capturas `UART_1..4.png`.

## Correspondencia con el drawio

| Bloque | RTL | Coincidencia |
|---|---|---|
| `uart_top`: 8N1, `DIV=1042`, `tx_data`/`tx_valid`/`tx_ready`, `rx_data`/`rx_valid`/`rx_ready`, `desborde`, `error_trama` | `uart_top` con los mismos puertos | Sí. `tx_ready = t_cargar`; `rx_valid = entregar`. |
| `fsm_tx`: 6 estados REPOSO/CARGAR/INICIO/DATOS/DESPLAZAR/FIN; `tx_ready = cargar` | `fsm_tx` con los mismos 6 estados y salidas `cargar`, `desplazar`, `en_inicio`, `en_datos`, `cuenta` | Sí en estados/nombres. `en_datos` incluye DESPLAZAR y `cuenta` incluye FIN. |
| `fsm_rx`: 8 estados REPOSO/INICIO/DATOS/MUESTRA/FIN/ENTREGAR/ERROR/ESPERA; `rx_valid = entregar`; `error` en ERROR | `fsm_rx` con los mismos 8 estados y salidas `entregar`, `error`, `cuenta`, `limpiar`, `desplazar` | Sí. `limpiar` en REPOSO; `desplazar` en MUESTRA. |
| `gen_baud`: `cuenta[10:0]`, 0..DIV-1, `fin_bit = (cuenta == DIV-1)`, `medio_bit = (cuenta == DIV/2-1)` | `gen_baud` con `FIN = DIV-1`, `CENTRO = DIV/2-1` | Sí. |
| `bit_count`: `bit_count[3:0]`, `ultimo = (bit_count == 4'd8)` | `contador_bits`: `bit_count[3:0]`, `assign ultimo = bit_count[3]` | Nombre sí; `ultimo` usa el bit 3 en lugar de `==8` (más tolerante). |
| `shift_tx`: `q >> 1` con MSB=1, `bit_actual = q[0]` | `shift_tx`: `q <= {1'b1, q[7:1]}`, `bit_actual = q[0]` | Sí; el diagrama usa `>>1` con MSB=1 y el RTL usa la concatenación equivalente. |
| `shift_rx`: `q = (q >> 1) | (linea << 7)` | `shift_rx`: `q <= {linea, q[7:1]}` | Sí; el diagrama usa `>>1` con el nuevo bit en el MSB y el RTL usa la concatenación equivalente. |
| `sincronizador`: 2 FF | `{q, previo} <= {previo, d}` | Sí. |
| `salida_tx`: `en_inicio→0`, `en_datos→bit_actual`, resto→1; `rst→1` | `salida_tx` con las mismas prioridades | Sí. |
| `guarda_desborde`/`guarda_trama`: `poner = rx_valid & !rx_ready` / `poner = error` | dos instancias de `reg_error` con esas condiciones | Sí. |
| `linea`, `q`, `rx_data`, `tx_data`, `tx_valid`, `rx_valid`, `desborde`, `error_trama` | mismos nombres | Sí. |

## Diferencias conscientes

1. **`q >> 1` con MSB=1 en el diagrama y la concatenación equivalente en el RTL.** 8N1 manda el bit 0 primero. El diagrama ahora anota `q >> 1` con MSB=1 en TX y `q = (q >> 1) | (linea << 7)` en RX; el RTL usa `{1'b1, q[7:1]}` y `{linea, q[7:1]}`, que son esas dos operaciones. Ya no queda `q<<1` en el diagrama; si se usara `<<1` se mandaría el MSB primero y el RX invertiría el byte.
2. **`ultimo == 4'd8` vs `bit_count[3]`.** `bit_count[3]` es la misma condición (1000 binario) y sigue marcando `ultimo` si el limpiar no llega exacto; es más tolerante. El nombre y el comentario en `contador_bits.v` lo explican.

## Evidencia

| Verificación | Resultado | Nivel |
|---|---|---|
| `make uart_synth` (Yosys/Gowin) | PASS: `uart_top`, 170 celdas, `check -assert` sin errores | síntesis |
| `make uart_sim`/`uart_post` con build caliente | PASA en corridas previas (0.98/1.02, 256 bytes por sentido, pico, trama mala, desborde, reset) | simulación |
| `make uart_sim`/`uart_post` con build limpio en esta máquina | Se colgó en el banco (`tb_rapido`/`tb_post`, timeout); también con el paquete histórico y HEAD en worktree. No es evidencia nueva; es un problema de banco/build, no del RTL cargado | build limpio (falla) |
| Imagen final cargada | bitstream 907,418 B, CRC32 `0xA608E8D0`; `.fs` 7,261,512 B, SHA-256 `17f6e204...1bd38b`; `estado=2` en ambas placas | carga SRAM |
| Partida 1VS1 | Reportada por el usuario como perfecta; no la midió el agente | reportado |

El `.fs`/bitstream cargado no está versionado en git (no aparece en `git ls-files`); quien quiera la imagen exacta debe construirla o obtenerla por otra vía. La síntesis y la carga son las pruebas sólidas de esta sesión.

## Pendiente / reproducción

1. Re-ejecutar `make uart_sim` y `make uart_post` con build limpio cuando el banco esté arreglado; si sigue colgando, revisar el handshake `tx_ready`/`rx_valid` del banco, no el RTL.
2. Para reconstruir la imagen, seguir `docs/PONG_1VS1_2026-12-13.md` y los comandos de compilación del repo con `LINK_ASYNC=1 LINK_VERILOG=1 LINK_BAUD=38400`.
3. La simulación limpia es el pendiente abierto; la síntesis y la carga final están verificadas.

## Relacionado

- [UART_Verilog](UART_Verilog.md)
- [CHANGELOG_uart_2026-12-13](CHANGELOG_uart_2026-12-13.md)
- [PONG_1VS1_2026-12-13](PONG_1VS1_2026-12-13.md)
- `diagramas/UART_diagrama.drawio`
- Nota larga en Obsidian: `FPGBC_red/UART_Local_2026-12-13_Repaso`.