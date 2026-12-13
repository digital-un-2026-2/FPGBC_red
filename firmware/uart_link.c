/* Con -DUART_LINK_WRAP se definen __wrap_hal_link_send/recv, para reemplazar con
 * -Wl,--wrap las versiones que ya trae hal_scene.c sin tocar ese archivo. */
#include "uart_link.h"
#include <generated/csr.h>

#ifdef UART_LINK_WRAP
#define ENVIAR  __wrap_hal_link_send
#define RECIBIR __wrap_hal_link_recv
void ENVIAR(uint8_t byte);
int  RECIBIR(void);
#else
#define ENVIAR  hal_link_send
#define RECIBIR hal_link_recv
#endif

#ifdef CSR_LINK32_BASE

enum {
    STATUS_TX_READY = 1u << 0,
    STATUS_RX_VALID = 1u << 1,
    CMD_SEND        = 1u << 0,
    CMD_POP         = 1u << 1,
    SIN_ELEGIR      = 0xFF,
};

/* Evita un bloqueo si el hardware se compiló en modo link32 y no llega SC. */
#define TX_WAIT_POLLS 100000u

static uint8_t rol = SIN_ELEGIR;

void hal_link_set_role(uint8_t role)
{
    if (role != HAL_LINK_HOST && role != HAL_LINK_GUEST)
        role = HAL_LINK_OFF;
    rol = role;
    link32_role_write(role);
}

void ENVIAR(uint8_t byte)
{
    uint32_t intentos = TX_WAIT_POLLS;

    if (rol == SIN_ELEGIR) hal_link_set_role(HAL_LINK_GUEST);
    if (rol == HAL_LINK_OFF) return;
    while (!(link32_status_read() & STATUS_TX_READY))
        if (--intentos == 0) return;
    link32_tx_data_write(byte);
    link32_cmd_write(CMD_SEND);
}

int RECIBIR(void)
{
    uint8_t byte;

    if (rol == SIN_ELEGIR) hal_link_set_role(HAL_LINK_GUEST);
    if (rol == HAL_LINK_OFF || !(link32_status_read() & STATUS_RX_VALID))
        return -1;
    byte = (uint8_t)link32_rx_data_read();
    link32_cmd_write(CMD_POP);
    return byte;
}

#else /* SoC sin el periférico: conservar la API sin acceder a hardware. */

void hal_link_set_role(uint8_t role) { (void)role; }
void ENVIAR(uint8_t byte) { (void)byte; }
int  RECIBIR(void) { return -1; }

#endif
