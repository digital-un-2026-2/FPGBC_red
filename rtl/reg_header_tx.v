`timescale 1ns/1ps
`default_nettype none
// Presencia TX: captura full antes de liberar la plaza.
module reg_header_tx(
    input wire clk, clear, load, input wire d, output reg q
);
always @(negedge clk) begin
    if (clear) q <= 1'd0;
    else if (load) q <= d;
end
endmodule
`default_nettype wire
