`timescale 1ns/1ps
`default_nettype none
// Solo HOST tiene permiso de conducir SC.
module decodificador_rol(
    input wire rst, input wire [1:0] grant, output wire host, enabled, sc_oe, data_oe
);
assign host = grant == 2'b01;
assign enabled = !rst && (host || grant == 2'b10);
assign sc_oe = !rst && host;
assign data_oe = enabled;
endmodule
`default_nettype wire
