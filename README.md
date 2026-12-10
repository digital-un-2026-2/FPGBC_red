# FPGBC_red

LINK32 intercambia palabras de 32 bits entre dos equipos por el puerto Link. El HOST genera SC; cada trama lleva un bit de presencia y 32 bits, primero el más significativo. Presencia cero significa «sin palabra»; una palabra de valor cero sí es válida.

- [Diagrama editable: flujo, caja negra, datapath y estados](diagramas/Link32_modular_01_flujo.drawio)
- [Periférico sintetizable: link32_top](rtl/link32_top.v)
- [Conexiones, traductor de nivel y prueba física](docs/conexiones.md)

## Simular y ver las ondas

Desde la raíz, con GNU Make, Icarus Verilog (`iverilog`, `vvp`) y GTKWave:

```sh
make test     # tres pruebas automáticas; no necesita pantalla
make sim      # FSM aislada; nombre ASCII del estado actual
make sim_per  # enlace completo entre HOST y GUEST
```

Los bancos y las dos vistas `.gtkw` están en `sim/`. Los VCD se generan en `build/`, no se versionan. Para abrir el enlace manualmente: `make ondas` y después `gtkwave build/link32.vcd sim/link32.gtkw`.

## Para integrar en FPGBC_digital_UN

1. Añadir `rtl/*.v` y el directorio de inclusión `rtl/` para `estados.vh`. Instanciar `link32_top`, no el top de demostración `eco_modular`. No definir `BENCH` para síntesis.
2. Conectar `clk_sys` y `rst` activo alto; mantener reset durante al menos una subida y una bajada. Establecer `grant`: `2'b01` HOST, `2'b10` GUEST; cambiar bajo reset. Solo un HOST por cable. En la compilación del SoC revisar tiempos de medio ciclo: la FSM decide en subida y el datapath escribe en bajada.
3. Adaptar los CSR al protocolo local. TX: presentar `tx_data[31:0]` y aceptar en bajada con `tx_valid && tx_ready`. RX: leer `rx_data` cuando `rx_valid`; leer no consume. Para consumir, dar `rx_ready` (POP). Si POP autoriza reemplazar un buzón lleno, mantenerlo desde la decisión en subida hasta la bajada de STORE. Exponer `overflow` y `frame_loss` para diagnóstico. No hay direcciones CSR asignadas en este repositorio.
4. Conectar `sc_in`, `data_in`, `sc_out`, `data_out` y sus permisos locales `sc_oe`/`data_oe` a los pads. Comprobar que UART u otro módulo no esté conduciendo esos mismos pines. Ajustar HALF/GAP/QUIET al reloj efectivo: el banco de placa divide `clk40`, no alimenta el periférico directamente a 40 MHz.

**Verificado:** RTL modular como HOST frente a ESP32, diez ecos físicos en orden. `placa_eco/` conserva solo el top de prueba, restricciones, banco y constructor (`bash placa_eco/build.sh`; requiere OSS CAD Suite con soporte Gowin). La integración en LiteX/FemtoRV/Pong y el intercambio físico entre dos FPGBC son pruebas distintas, pendientes.