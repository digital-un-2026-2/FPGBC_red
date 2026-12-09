`timescale 1ns/1ps
`default_nettype none
// Contador y comparador RX. En el último bit SH_R y FIN_R coinciden.
module control_rx(
    input wire clk, core_cs, E, input wire [3:0] state, output wire sh_r, fin_r, ultimo, output reg [4:0] bit_count
);
`include "estados.vh"
assign ultimo = bit_count == 5'd31;
assign fin_r = core_cs && state == WORD_RX;
assign sh_r = core_cs && ((state == NEXT_BIT && E) || fin_r);
always @(negedge clk) begin
    if (!core_cs || fin_r) bit_count <= 0;
    else if (sh_r) bit_count <= bit_count + 1'b1;
end
endmodule
`default_nettype wire
