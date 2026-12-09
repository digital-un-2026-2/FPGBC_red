`timescale 1ns/1ps
`default_nettype none
// Dos etapas; solo la segunda alimenta el datapath.
module sync_datos(
    input wire clk, rst, data_in, output wire di_sync
);
(* ASYNC_REG="TRUE" *) reg [1:0] ff;
always @(negedge clk) begin
    if (rst) ff <= 0; else ff <= {ff[0],data_in};
end
assign di_sync = ff[1];
endmodule
`default_nettype wire
