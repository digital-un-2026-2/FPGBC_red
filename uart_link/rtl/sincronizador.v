`timescale 1ns/1ps
`default_nettype none
// Dos registros para traer el hilo de datos al reloj de esta consola. BAJADA.
module sincronizador (input wire clk, rst, d, output reg q);
reg previo;
always @(negedge clk)
    if (rst) {q, previo} <= 2'b11;
    else     {q, previo} <= {previo, d};
endmodule
`default_nettype wire
