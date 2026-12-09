`timescale 1ns/1ps
`default_nettype none
// Palabra reservada para toda la trama.
module reg_active_word(
    input wire clk, clear, load, input wire [31:0] d, output reg [31:0] q
);
always @(negedge clk) begin
    if (clear) q <= 32'd0;
    else if (load) q <= d;
end
endmodule
`default_nettype wire
