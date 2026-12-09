`timescale 1ns/1ps
`default_nettype none
// Una muestra del cuerpo; no es la palabra completa.
module reg_core_rx(
    input wire clk, clear, load, input wire d, output reg q
);
always @(negedge clk) begin
    if (clear) q <= 1'd0;
    else if (load) q <= d;
end
endmodule
`default_nettype wire
