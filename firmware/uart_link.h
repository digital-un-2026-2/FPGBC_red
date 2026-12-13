#ifndef FPGBC_UART_LINK_H
#define FPGBC_UART_LINK_H

#include <stdint.h>

/* Bytes entre dos FPGBC por la UART del puerto Link (8N1, 38400).
 * El periférico arranca apagado: la primera llamada a enviar o recibir lo enciende. */
enum { HAL_LINK_OFF = 0, HAL_LINK_HOST = 1, HAL_LINK_GUEST = 2 };

/* Opcional. Con UART, HOST y GUEST hacen lo mismo; OFF apaga el puerto.
 * Cambiar de rol vacía las colas. */
void hal_link_set_role(uint8_t role);

/* Espera espacio en la cola de 64 bytes, no una respuesta de la otra consola. */
void hal_link_send(uint8_t byte);

/* No bloqueante: devuelve 0..255, o -1 si no hay dato o periférico. */
int hal_link_recv(void);

#endif
