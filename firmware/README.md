# Usar LINK32 desde el juego

La biblioteca transporta un byte por palabra LINK32, en los 8 bits bajos. Pong puede conservar su protocolo de paquetes (`link.c`): solo cambia la implementación que envía y recibe cada byte.

## Integración en el firmware de la FPGA

1. Añade `link32.c` a las fuentes del juego y la carpeta que contiene `link32.h` a la ruta de inclusión (`-I`). Usa el `generated/csr.h` generado por LiteX para tu SoC.
2. Excluye las definiciones UART de `hal_link_send` y `hal_link_recv` de esa compilación: si enlazas ambas implementaciones, tendrás símbolos duplicados. Conserva el resto de la HAL y la implementación de PC.
3. Incluye `link32.h` donde necesites las funciones. No hace falta una llamada de inicialización.

## Ejemplo mínimo

```c
#include "link32.h"

void enviar_boton(uint8_t boton)
{
    hal_link_send(boton);  // Espera espacio local, no confirmación del receptor.
}

int leer_boton(void)
{
    return hal_link_recv();  // 0..255: byte recibido; -1: nada disponible.
}
```

Al recibir, guarda el resultado en un `int` y comprueba si es `>= 0` antes de convertirlo a `uint8_t`: `0` y `255` son datos válidos. La recepción nunca espera. El envío sí puede esperar si el buzón está lleno; no tiene tiempo de espera máximo.

## Si el SoC no tiene LINK32

La biblioteca comprueba `CSR_LINK32_BASE` en `generated/csr.h`. Si no está definido, compila sin acceder a los registros: enviar descarta el byte y recibir devuelve `-1`. No definas esa macro a mano.
