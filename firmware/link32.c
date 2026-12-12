#include "link32.h"
#include <generated/csr.h>

#ifdef CSR_LINK32_BASE

enum {
    STATUS_TX_READY = 1u << 0,
    STATUS_RX_VALID = 1u << 1,
    CMD_SEND        = 1u << 0,
    CMD_CONSUME     = 1u << 1,
};

void hal_link_send(uint8_t byte)
{
    while (!(link32_status_read() & STATUS_TX_READY)) {
        /* No sobrescribir el buzón de transmisión. */
    }
    link32_tx_data_write(byte);
    link32_cmd_write(CMD_SEND);
}

int hal_link_recv(void)
{
    if (!(link32_status_read() & STATUS_RX_VALID))
        return -1;

    uint8_t byte = (uint8_t)link32_rx_data_read();
    link32_cmd_write(CMD_CONSUME);
    return byte;
}

#else /* SoC sin LINK32: conservar la API sin acceder a hardware. */

void hal_link_send(uint8_t byte)
{
    (void)byte;
}

int hal_link_recv(void)
{
    return -1;
}

#endif
