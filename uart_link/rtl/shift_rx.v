`timescale 1ns/1ps
`default_nettype none
// Junta los bits recibidos, primero el menos significativo. BAJADA.
module shift_rx (input wire clk, desplazar, d, output reg [7:0] q);
always @(negedge clk)
    if (desplazar) q <= {d, q[7:1]};
endmodule
`default_nettype wire
