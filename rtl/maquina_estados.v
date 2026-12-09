`timescale 1ns/1ps
`default_nettype none
// Registro de 15 estados en ↑clk. Las pausas abortan la transferencia, no el buzón local.
module maquina_estados(
    input wire clk, enabled, R, F, quiet, low_gap, header_tx, header_rx, ultimo, space, E,
    output reg [3:0] state, output wire ld_a, ld_h, ld_bit, show_body, core_cs, pub, set_ov, output reg set_loss
);
`include "estados.vh"
reg armado;
reg [3:0] siguiente;
wire en_trama = state >= HDR_TX && state <= WORD_RX;
wire abortar = quiet && en_trama;
// Decisión combinacional; la transición solo ocurre en la subida local.
always @* begin
    siguiente = state;
    case (state)
        INICIO:     if (armado && R) siguiente=HDR_TX;
        HDR_TX:     siguiente=CHECK_FULL;
        CHECK_FULL: if (header_tx) siguiente=CLEAR_FULL; else if (F) siguiente=HDR_RX;
        CLEAR_FULL: if (F) siguiente=HDR_RX;
        HDR_RX:     if (R) siguiente=INIT_BODY;
        INIT_BODY:  siguiente=BIT_RX;
        BIT_RX:     if (F) siguiente=CHECK_LAST;
        CHECK_LAST: siguiente=ultimo ? WORD_RX : NEXT_BIT;
        NEXT_BIT:   if (R) siguiente=BIT_RX;
        WORD_RX:    siguiente=CHECK_HDR;
        CHECK_HDR:  siguiente=header_rx ? CHECK_FREE : END_FRAME;
        CHECK_FREE: siguiente=space ? STORE : OVERFLOW;
        STORE, OVERFLOW: siguiente=END_FRAME;
        END_FRAME:  if (low_gap) siguiente=INICIO;
        default:    siguiente=INICIO;
    endcase
end
always @(posedge clk) begin
    if (!enabled) begin state<=INICIO; armado<=0; set_loss<=0; end
    else begin
        state <= abortar ? INICIO : siguiente;
        set_loss <= abortar;
        if (low_gap) armado<=1;
        else if (abortar || (state==INICIO && R)) armado<=0;
    end
end
assign ld_a      = enabled && state==HDR_TX;
assign ld_h      = enabled && state==HDR_RX && E;
assign ld_bit    = enabled && state==CHECK_LAST;
assign show_body = enabled && state>=INIT_BODY && state<=WORD_RX;
assign core_cs   = enabled && state>=INIT_BODY && state<=OVERFLOW;
assign pub       = enabled && state==STORE;
assign set_ov    = enabled && state==OVERFLOW;
`ifdef BENCH
// Solo simulación: en GTKWave seleccionar formato ASCII.
reg [8*40:1] state_name;
always @* begin
    case (state)
        INICIO:     state_name = "INICIO";
        HDR_TX:     state_name = "HDR_TX";
        CHECK_FULL: state_name = "CHECK_FULL";
        CLEAR_FULL: state_name = "CLEAR_FULL";
        HDR_RX:     state_name = "HDR_RX";
        INIT_BODY:  state_name = "INIT_BODY";
        BIT_RX:     state_name = "BIT_RX";
        CHECK_LAST: state_name = "CHECK_LAST";
        NEXT_BIT:   state_name = "NEXT_BIT";
        WORD_RX:    state_name = "WORD_RX";
        CHECK_HDR:  state_name = "CHECK_HDR";
        CHECK_FREE: state_name = "CHECK_FREE";
        STORE:      state_name = "STORE";
        OVERFLOW:   state_name = "OVERFLOW";
        END_FRAME:  state_name = "END_FRAME";
        default:    state_name = "DESCONOCIDO";
    endcase
end
`endif
endmodule
`default_nettype wire
