# Usar el puerto Link desde el juego

`uart_link.c` envía y recibe bytes por la UART. Pong conserva su protocolo de paquetes (`link.c`): solo cambia cómo se mueve cada byte.

```c
#include "uart_link.h"

hal_link_send(0x42);          // espera espacio en la cola, no una respuesta
int c = hal_link_recv();      // 0..255 = byte recibido; -1 = nada
```

Guarda el resultado en un `int` y comprueba que sea `>= 0` antes de convertirlo: `0` y `255` son datos válidos.

El periférico arranca apagado. La primera llamada a enviar o recibir lo enciende; `hal_link_set_role()` es opcional y sirve para apagarlo o vaciar las colas.

## Agregarlo a un juego

1. Añade `uart_link.c` a las fuentes y esta carpeta a la ruta de inclusión (`-I`).
2. Si el juego **no** define `hal_link_send` ni `hal_link_recv`, no hace falta nada más.
3. Si **ya** las define, como `hal_scene.c` de Pong en `FPGBC_digital_UN`, compila con `-DUART_LINK_WRAP` y enlaza con:

```
-Wl,--wrap=hal_link_send -Wl,--wrap=hal_link_recv
```

Si el SoC no tiene el periférico (`CSR_LINK32_BASE` no existe), todo compila igual: enviar descarta el byte y recibir devuelve `-1`.
