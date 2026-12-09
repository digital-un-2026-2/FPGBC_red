`timescale 1ns/1ps
`default_nettype none
// En coincidencias prevalecen la nueva palabra aceptada y la publicación RX.
module control_buzones(
    input wire clk, enabled, tx_valid, rx_ready, ld_a, pub, output reg full, rx_valid, output wire tx_ready, ld_p, space
);
assign tx_ready = enabled && !full;
assign ld_p = tx_valid && tx_ready;
assign space = !rx_valid || rx_ready;
always @(negedge clk) begin
    if (!enabled) begin full <= 0; rx_valid <= 0; end
    else begin
        if (ld_p) full <= 1; else if (ld_a && full) full <= 0;
        if (pub) rx_valid <= 1; else if (rx_ready) rx_valid <= 0;
    end
end
endmodule
`default_nettype wire
