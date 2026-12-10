# Puerto Link: FPGBC HOST ↔ ESP32

Este cableado corresponde al ensayo de eco. Los números de la columna FPGA son pines del **chip Gowin**, no contactos de la clavija. SO y SI se nombran desde la FPGA. Véanse la [foto de conexiones](conexiones.jpeg) y las [restricciones usadas](../placa_eco/board.cst).

| Señal | Origen | Destino |
|---|---|---|
| SC | FPGA 30 | ESP32 GPIO25 |
| SO | FPGA 27 | ESP32 GPIO26 |
| SI | ESP32 GPIO27 | FPGA 28 |
| GND | GND de la FPGBC | GND de la ESP32 |

El pin FPGA 29 controla OE **localmente**; no se conecta a la ESP32. El inventario de la placa identifica el traductor como **TXS0101** (marca TT5). Adapta niveles lógicos, no genera una tensión de alimentación: OE bajo deja las salidas en alta impedancia; OE alto habilita el canal, no elige dirección ni arbitra transmisores. [Ficha técnica oficial — Texas Instruments (PDF)](https://www.ti.com/lit/ds/symlink/txs0101.pdf).

Cablear sin alimentación, identificar cada hilo por continuidad y comprobar niveles compatibles. Alimentar cada placa por separado; no unir VCC/5V/3V3 ni aplicar 5 V a los GPIO de la ESP32.

## Cómo se comprobó

Con el firmware de eco en la ESP32 y `eco_modular.fs` en SRAM, consultar `STATUS` por USB a 115200. Solo tras `SYNC=1 GPIO27=Hi-Z` enviar `START` con salto de línea. La ESP32 envía diez palabras distintas y exige cada eco en la trama siguiente. [Registro del ensayo físico 10/10](eco_modular_10de10.log). `SYNC=1` por sí solo no prueba datos. Si no sincroniza, revisar SC y tierra; si sincroniza pero el eco falla, comprobar SI y SO por separado. El modo GUEST de la FPGA no se validó en este montaje.
