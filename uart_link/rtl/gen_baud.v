`timescale 1ns/1ps
`default_nettype none
// Mide la duracion de cada bit. BAJADA. Sin habilita vuelve a cero.
module gen_baud #(parameter integer DIV = 1042) (
    input  wire clk, habilita,
    output reg  fin_bit, medio_bit     // un ciclo al final y en el centro de cada bit
);
localparam integer W = $clog2(DIV);
localparam [W-1:0] FINAL = DIV - 1, CENTRO = DIV/2 - 1;
reg [W-1:0] cuenta;
always @(negedge clk)
    if (!habilita) begin
        cuenta <= 0; fin_bit <= 1'b0; medio_bit <= 1'b0;
    end else begin
        cuenta    <= (cuenta == FINAL) ? {W{1'b0}} : cuenta + 1'b1;
        fin_bit   <= (cuenta == FINAL);
        medio_bit <= (cuenta == CENTRO);
    end
endmodule
`default_nettype wire
