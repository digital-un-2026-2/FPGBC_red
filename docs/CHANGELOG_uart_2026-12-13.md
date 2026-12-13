# Cambios: UART en Verilog y adaptador LiteX (2026-12-13)

Rama local: `feat/uart-link32`. No se hizo push.

## Agregado

- `uart_link/rtl/`: UART 8N1 en Verilog con `uart_top`, `fsm_tx`, `fsm_rx`, `gen_baud`, `contador_bits`, `shift_tx`, `shift_rx`, `salida_tx`, `sincronizador` y `reg_error`.
- `uart_link/sim/tb_uart.v`: banco de 256 bytes en cada sentido, dos relojes con ±2%, pico corto, trama mala, desborde y reset.
- `uart_link/Makefile`: `sim`, `ondas`, `synth` y `post`.
- `docs/UART_Verilog.md`: contrato, flancos, integración, pruebas y cableado.
- `docs/PONG_1VS1_2026-12-13.md`: imagen final, SHA/carga y jugada.
- `diagramas/UART_diagrama.drawio` y capturas `UART_1..4.png`; el diagrama anota `q >> 1` con MSB=1 y `bit_count`, y el RTL usa `q <= {1'b1, q[7:1]}` en TX y `q <= {linea, q[7:1]}` en RX, con `bit_count[3]` como `ultimo`.

## Modificado

- `gateware/cores/link32_litex.py`: versión final con `RoleControl`, `Link32Queue`, `AsyncByteLink` y `UartVerilog`; selección por `LINK_ASYNC`/`LINK_VERILOG`; CSR `role`, `diag_rate`, `diag_level`; antirrebote y reset al cambiar de rol.
- `rtl/link32_top.v`: nuevo parámetro `FILTRO` y uso de `filtro_sc` para SC y datos.
- `rtl/filtro_sc.v`: antirrebote configurable.
- `Makefile`: incluye `filtro_sc.v` en `PER_OBJS`; agrega `uart_sim`, `uart_synth`, `uart_post`, `uart_clean`; `clean` limpia también `uart_link/build`.
- Commit local `3229d0c` (sin push): `contador_bits.v` renombra `n`→`bit_count`; `shift_tx.v`/`shift_rx.v` documentan el LSB-first a la derecha; `tb_uart.v` sensibiliza a `ultimo` para compilar con el renombre. No cambia la lógica del enlace.
- `README.md`: sección UART, estructura y modo de compilación por transporte.
- `docs/conexiones.md` no se reemplaza: sigue documentando el ensayo de eco con ESP32; la UART FPGBC-FPGBC está en `docs/UART_Verilog.md`.

## Verificado

- `make uart_sim` en `uart_link`: PASA en 0.98 y 1.02 de desvío.
- `make uart_post`: PASA sobre el netlist sintetizado.
- `make test` del LINK32: PASS (FSM, enlace completo, buzones).
- `make synth` del LINK32: 0 problemas; `make uart_synth`: sintetiza `uart_top`.
- Imagen final cargada en las dos placas: bitstream 907,418 bytes, CRC32 `0xA608E8D0`, estado=2.
- Ojo: con build limpio en esta máquina `make uart_sim`/`make uart_post` se colgaron en el banco (también con el paquete histórico y con HEAD en un worktree); los PASA de arriba corresponden a builds calientes. La síntesis y la carga final son sólidas. Ver [UART_Repaso_2026-12-13](UART_Repaso_2026-12-13.md) y la nota Obsidian `FPGBC_red/UART_Local_2026-12-13_Repaso`.

## Pendiente

- Partida real 1VS1 con remotes y las dos placas con el cable UART. Esa prueba la hace el usuario; no se declara PASS sin ella.