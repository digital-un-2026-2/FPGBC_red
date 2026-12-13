`timescale 1ns/1ps
`default_nettype none
// Elige inicio (0), dato o reposo/fin (1) y lo registra para que el cable no tenga picos. BAJADA.
module salida_tx (input wire clk, rst, en_inicio, en_datos, bit_actual, output reg tx);
always @(negedge clk)
    if (rst)            tx <= 1'b1;
    else if (en_inicio) tx <= 1'b0;
    else if (en_datos)  tx <= bit_actual;
    else                tx <= 1'b1;
endmodule
`default_nettype wire
