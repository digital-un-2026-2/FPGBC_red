`timescale 1ns/1ps
`default_nettype none
// Indicadores retenidos; la FSM entrega pulsos, no los flags directamente.
module reg_diagnostico(
    input wire clk, enabled, set_ov, set_loss, output reg overflow, frame_loss
);
always @(negedge clk) begin
    if (!enabled) begin overflow <= 0; frame_loss <= 0; end
    else begin
        if (set_ov) overflow <= 1;
        if (set_loss) frame_loss <= 1;
    end
end
endmodule
`default_nettype wire
