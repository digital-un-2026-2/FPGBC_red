`timescale 1ns/1ps
`default_nettype none
// Recuerda un error hasta el reset. BAJADA.
module reg_error (input wire clk, rst, poner, output reg q);
always @(negedge clk)
    if (rst)        q <= 1'b0;
    else if (poner) q <= 1'b1;
endmodule
`default_nettype wire
