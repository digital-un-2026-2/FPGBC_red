`timescale 1ns/1ps
`default_nettype none
// Control local TX: una carga inicial; después, solo desplazamientos habilitados.
module control_tx(
    input wire clk, core_cs, T, input wire [3:0] state, output wire ld_t, sh_t, output reg tx_active
);
`include "estados.vh"
assign ld_t = core_cs && state == INIT_BODY;
assign sh_t = core_cs && T;
always @(negedge clk) begin
    if (!core_cs) tx_active <= 0; else if (ld_t) tx_active <= 1;
end
endmodule
`default_nettype wire
