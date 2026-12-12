#ifndef FPGBC_LINK32_H
#define FPGBC_LINK32_H

#include <stdint.h>

/* HAL de Pong: un byte en los 8 bits bajos de cada palabra LINK32.
 * Espera espacio en TX, no una respuesta. Sin LINK32, descarta el byte. */
void hal_link_send(uint8_t byte);

/* No bloqueante: devuelve 0..255, o -1 si no hay dato o periférico. */
int hal_link_recv(void);

#endif
