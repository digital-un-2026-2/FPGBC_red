`timescale 1ns/1ps
`default_nettype none
// Cuenta los bits de datos. BAJADA. ultimo = ya pasaron los 8.
module contador_bits (input wire clk, limpiar, contar, output wire ultimo);
reg [3:0] n;
always @(negedge clk)
    if (limpiar)     n <= 4'd0;
    else if (contar) n <= n + 4'd1;
assign ultimo = n[3];
endmodule
`default_nettype wire
