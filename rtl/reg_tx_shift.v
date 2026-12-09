`timescale 1ns/1ps
`default_nettype none
// Carga completa o desplazamiento MSB primero.
module reg_tx_shift(
    input wire clk, clear, load, shift, input wire [31:0] d, output reg [31:0] q
);
always @(negedge clk) begin
    if (clear) q <= 0;
    else if (load) q <= d;
    else if (shift) q <= q << 1;
end
endmodule
`default_nettype wire
