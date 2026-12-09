`timescale 1ns/1ps
`default_nettype none
// HOST: 1 pulso de cabecera + 32 de datos, seguido de pausa baja.
module generador_sc #(
    parameter integer HALF=24, GAP=192
) (
    input wire clk, rst, host, output reg sc_out
);
localparam W = (GAP > HALF ? $clog2(GAP+1) : $clog2(HALF+1));
reg [W-1:0] timer;
reg [5:0] pulso;
reg pausa;
always @(negedge clk) begin
    if (rst || !host) begin timer<=0; pulso<=0; pausa<=1; sc_out<=0; end
    else if (pausa) begin
        if (timer == GAP-1) begin timer<=0; pausa<=0; sc_out<=1; end
        else timer<=timer+1'b1;
    end else if (timer == HALF-1) begin
        timer<=0; sc_out<=!sc_out;
        if (sc_out) begin
            if (pulso==32) begin pausa<=1; pulso<=0; end
            else pulso<=pulso+1'b1;
        end
    end else timer<=timer+1'b1;
end
endmodule
`default_nettype wire
