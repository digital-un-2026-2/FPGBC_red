`timescale 1ns/1ps
`default_nettype none
// Salida serie deshabilitada fuera del cuerpo.
module puerta_tx(
    input wire core_cs, tx_active, msb, output wire core_tx
);
assign core_tx = core_cs && tx_active && msb;
endmodule
`default_nettype wire
