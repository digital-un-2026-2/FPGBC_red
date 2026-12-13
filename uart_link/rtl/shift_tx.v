`timescale 1ns/1ps
`default_nettype none
// Guarda el byte y lo saca bit a bit, primero el menos significativo. BAJADA.
module shift_tx (input wire clk, cargar, desplazar, input wire [7:0] d, output wire bit_actual);
reg [7:0] q;
always @(negedge clk)
    if (cargar)         q <= d;
    else if (desplazar) q <= {1'b1, q[7:1]};
assign bit_actual = q[0];
endmodule
`default_nettype wire
