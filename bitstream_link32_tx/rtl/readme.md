# Enlace Serial Síncrono de 32 Bits (Puerto Link)

Este directorio contiene la implementación en Verilog HDL del subsistema de comunicación serial síncrona full-duplex de 32 bits, junto con los diagramas de flujo y arquitectura en formato **draw.io** que documentan y sustentan el comportamiento y la verificación de cada módulo.

---

## Estructura de Archivos

| Archivo | Tipo | Descripción |
| :--- | :--- | :--- |
| `serial_endpoint.v` | Módulo RTL | Núcleo serial full-duplex de 32 bits (desplazamiento TX en flanco de subida y captura RX en flanco de bajada). |
| `sala_transport.v` | Módulo RTL | Controlador de protocolo y máquina de estados (FSM) de 33 pulsos (`1` bit de presencia + `32` bits de carga útil) con sincronización entre dominios de reloj. |
| `link32_tx.v` | Módulo RTL (Top/Demo) | Transmisor autónomo con divisor de reloj (`÷256`), liberación síncrona de reset y generador de 10 tramas válidas (`32'h12345678`) seguidas de tramas vacías. |
| `tb_serial_pingpong.drawio` | Diagrama | Flujo de operación y verificación bidireccional del núcleo `serial_endpoint.v`. |
| `tb_sala.drawio` | Diagrama | Arquitectura de integración full-duplex (`A ↔ B`), arbitraje de roles (`HOST`/`GUEST`) y pruebas de borde de `sala_transport.v`. |
| `tb_link32.drawio` | Diagrama | Secuencia de temporización, aislamiento en reset y transmisión de tramas de `link32_tx.v`. |
| `README.md` | Documentación | Guía técnica de los módulos y referencia de los diagramas del directorio. |

---

## Descripción de los Módulos Verilog

### 1. `serial_endpoint.v` — Núcleo de Desplazamiento Serial
Implementa el registro de desplazamiento bidireccional de 32 bits con transmisión **MSB-first**:
* **Reset asíncrono (`!cs`):** Reinicia los registros de corrimiento (`tx_shift`, `rx_shift`), los contadores de bits (`bit_count`, `tx_bit_count`) y las banderas `tx_active` y `data_valid`.
* **Transmisor (`posedge clk`):** En el primer flanco positivo con `cs = 1`, carga `tx_data` en `tx_shift` y activa `tx_active`. Desplaza un bit por ciclo y, al alcanzar `tx_bit_count == 5'd31`, recarga automáticamente la siguiente palabra sin necesidad de desactivar `cs`.
* **Receptor (`negedge clk`):** Muestrea `rx` cuando `tx_active = 1`. Al completar los 32 flancos (`bit_count == 5'd31`), publica la palabra reconstruida en `rx_data[31:0]` y genera un pulso de un ciclo en `data_valid`.
* **Depuración:** Expone `bit_count`, `tx_complete_word`, `debug_tx_shift` y `debug_rx_shift` para inspección en **GTKWave**.

### 2. `sala_transport.v` — Protocolo de 33 Pulsos y Sincronización
Encapsula una instancia de `serial_endpoint` y gestiona el enlace físico de 3 líneas de señal (`SC`, `TX`, `RX` + `GND`) entre dos sistemas con relojes independientes (`clk_sys`):
* **Asignación de roles (`grant[1:0]`):**
  * `2'b01` (**HOST**): Habilita la salida de reloj (`sc_oe = 1`) y genera las tramas de 33 pulsos (`HALF = 24` ciclos por semiperiodo, `PAUSE = 192` ciclos de silencio entre tramas).
  * `2'b10` (**GUEST**): Mantiene `sc_oe = 0` y sincroniza el reloj externo `sc_in`.
  * `2'b00` / `2'b11` o `rst = 1`: Deshabilita los drivers (`sc_oe = 0`, `data_oe = 0`) y reinicia buzones y banderas.
* **Cruce de dominios de reloj (CDC):** Utiliza sincronizadores de doble flip-flop (`sc_sync`, `di_sync`) para detectar flancos de subida (`rising`) y bajada (`falling`) sin metaestabilidad.
* **Máquina de estados (FSM):**
  1. `WAIT_GAP` (`0`): Espera una pausa baja calificada (`QUAL = 64` ciclos sin flancos con `SC = 0`).
  2. `ARMED` (`1`): En el primer flanco de subida (`↑SC`), captura el buzón `pending` en `active_word` y prepara el bit de presencia `header_tx`.
  3. `HEADER` (`2`): En el flanco de bajada (`↓SC`), muestrea el bit de presencia remoto (`header_rx`) y habilita `core_cs = 1`.
  4. `BODY` (`3`): Transfiere los 32 bits de datos (`show_body = 1`). Al recibir `core_valid`, almacena `rx_data` solo si `header_rx = 1` (distinguiendo tramas vacías de la palabra válida `32'h00000000`) y reporta `overflow` si el buzón RX no había sido leído.
  5. `DONE` (`4`): Ignora flancos adicionales hasta detectar la siguiente pausa baja válida; si una pausa interrumpe `HEADER` o `BODY`, activa `frame_loss`.

### 3. `link32_tx.v` — Generador Autónomo de Prueba
Módulo de nivel superior diseñado para pruebas en hardware o simulación sin CPU:
* **Divisor de reloj:** Divide `clk40` ($40\text{ MHz}$) por $2^{\text{DIV\_BITS}}$ (`DIV_BITS = 8` $\rightarrow$ reloj interno `core` de $156.25\text{ kHz}$).
* **Liberación de reset:** Retarda la salida de reset mediante un registro de desplazamiento de 8 etapas (`release_pipe[7:0]`) sincronizado con `core`.
* **Secuencia de prueba:** Configura `sala_transport` como **HOST** (`grant = 2'b01`) y transmite `10` tramas válidas con el patrón `32'h12345678`, pasando posteriormente a emitir tramas vacías (`tx_valid = 0`).

---

## Visualización de los Diagramas (`.drawio`)

Los archivos `.drawio` incluidos en este directorio siguen un formato estandarizado ($1280 \times 900\text{ px}$) con bloques codificados por función (inicialización, configuración, flujo TX/RX, decisiones y criterios `PASS`).

Para abrirlos o editarlos en Linux:
* **Aplicación de escritorio:** Abrir directamente con **draw.io** (`flatpak run com.jgraph.drawio.desktop`).
* **VS Code:** Instalar la extensión *Draw.io Integration* (`hediet.vscode-drawio`) para visualizarlos junto al código Verilog.