`timescale 1ns/1ps
`default_nettype none
// Junta los bits recibidos, primero el menos significativo. BAJADA.
// El diagrama anota q = (q >> 1) | (linea << 7); aquí se acumula LSB-first: el bit nuevo
// entra por el MSB y tras 8 bits q[0] es el primer bit recibido.
module shift_rx (input wire clk, desplazar, d, output reg [7:0] q);
always @(negedge clk)
    if (desplazar) q <= {d, q[7:1]};
endmodule
`default_nettype wire
