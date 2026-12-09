`timescale 1ns/1ps
`default_nettype none
// Selecciona cabecera o cuerpo.
module mux_datos(
    input wire show_body, header_tx, core_tx, output wire data_out
);
assign data_out = show_body ? core_tx : header_tx;
endmodule
`default_nettype wire
