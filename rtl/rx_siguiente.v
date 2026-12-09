`timescale 1ns/1ps
`default_nettype none
// Lógica combinacional: inserta el bit nuevo en la posición 0.
module rx_siguiente(
    input wire [31:0] rx_shift, input wire core_rx, output wire [31:0] siguiente
);
assign siguiente = {rx_shift[30:0],core_rx};
endmodule
`default_nettype wire
