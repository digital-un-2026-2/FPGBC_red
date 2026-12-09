`timescale 1ns/1ps
`default_nettype none
// E: primer ciclo de un estado. T: entrada a BIT desde NEXT, no el primer bit.
module control_entrada(
    input wire clk, enabled, input wire [3:0] state, output wire E, T
);
`include "estados.vh"
reg [3:0] anterior;
always @(posedge clk) begin
    if (!enabled) anterior <= INICIO; else anterior <= state;
end
assign E = anterior != state;
assign T = state == BIT_RX && anterior == NEXT_BIT;
endmodule
`default_nettype wire
