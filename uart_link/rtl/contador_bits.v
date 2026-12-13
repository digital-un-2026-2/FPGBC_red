`timescale 1ns/1ps
`default_nettype none
// Cuenta los bits de datos. BAJADA. ultimo = ya pasaron los 8.
// Se usa bit_count[3] en lugar de ==8 para seguir marcando ultimo si el
// contador no se limpia exactamente en el byte siguiente (más tolerante).
module contador_bits (input wire clk, limpiar, contar, output wire ultimo);
reg [3:0] bit_count;
always @(negedge clk)
    if (limpiar)     bit_count <= 4'd0;
    else if (contar) bit_count <= bit_count + 4'd1;
assign ultimo = bit_count[3];
endmodule
`default_nettype wire
