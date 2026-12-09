`timescale 1ns/1ps
`default_nettype none
// SC solo se muestrea; no se usa como reloj de registros.
module detector_sc #(
    parameter integer QUIET=64
) (
    input wire clk, enabled, host, sc_out, sc_in, output wire R, F, quiet, low_gap
);
(* ASYNC_REG="TRUE" *) reg [1:0] ff;
reg previo;
reg [$clog2(QUIET+1)-1:0] sin_flancos;
always @(negedge clk) begin
    if (!enabled) begin ff<=0; previo<=0; sin_flancos<=0; end
    else begin
        ff<={ff[0],host ? sc_out : sc_in}; previo<=ff[1];
        if (R || F) sin_flancos<=0;
        else if (sin_flancos < QUIET) sin_flancos<=sin_flancos+1'b1;
    end
end
assign R=ff[1] && !previo;
assign F=!ff[1] && previo;
assign quiet=(sin_flancos==QUIET) && !R && !F;
assign low_gap=quiet && !ff[1];
endmodule
`default_nettype wire
