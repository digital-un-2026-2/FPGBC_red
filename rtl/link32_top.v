`timescale 1ns/1ps
`default_nettype none
// Top estructural LINK32. HOST produce SC; la MC y el datapath usan exclusivamente clk_sys.
module link32_top #(
    parameter integer HALF=24, GAP=192, QUIET=64, FILTRO=0
) (
    input clk_sys, rst, input [1:0] grant, input sc_in, data_in, output sc_out, sc_oe, data_out, data_oe, input [31:0] tx_data, input tx_valid, output tx_ready, output [31:0] rx_data, output rx_valid, input rx_ready, output overflow, frame_loss
);
// Interfaz de transporte: el adaptador CSR y los buffers de pines son externos.
wire host,enabled,R,F,quiet,low_gap,di_sync;
wire full,ld_p,space,ld_a,ld_h,ld_bit,show_body,core_cs,pub,set_ov,set_loss;
wire E,T,header_tx,header_rx,core_rx,core_tx,tx_active,ld_t,sh_t,sh_r,fin_r,ultimo;
wire [3:0] state;
wire [4:0] bit_count;
wire [31:0] pending,active_word,tx_shift,rx_shift,siguiente,core_word;
wire clear_local=!enabled, clear_core=!core_cs;

decodificador_rol rol(.rst(rst),.grant(grant),.host(host),.enabled(enabled),.sc_oe(sc_oe),.data_oe(data_oe));
generador_sc #(.HALF(HALF),.GAP(GAP)) reloj_cable(.clk(clk_sys),.rst(rst),.host(host),.sc_out(sc_out));
wire sc_limpio, dato_limpio;
// El dato se retrasa el doble que SC: se muestrea su valor anterior al flanco, aunque el otro extremo ya lo haya soltado.
filtro_sc #(.FILTRO(2*FILTRO)) antirrebote_dato(.clk(clk_sys),.enabled(enabled),.d(data_in),.q(dato_limpio));
filtro_sc #(.FILTRO(FILTRO)) antirrebote(.clk(clk_sys),.enabled(enabled),.d(sc_in),.q(sc_limpio));
detector_sc #(.QUIET(QUIET)) detector(.clk(clk_sys),.enabled(enabled),.host(host),.sc_out(sc_out),.sc_in(sc_limpio),.R(R),.F(F),.quiet(quiet),.low_gap(low_gap));
sync_datos sincronizador(.clk(clk_sys),.rst(clear_local),.data_in(dato_limpio),.di_sync(di_sync));
maquina_estados mc(.clk(clk_sys),.enabled(enabled),.R(R),.F(F),.quiet(quiet),.low_gap(low_gap),.header_tx(header_tx),.header_rx(header_rx),.ultimo(ultimo),.space(space),.E(E),.state(state),.ld_a(ld_a),.ld_h(ld_h),.ld_bit(ld_bit),.show_body(show_body),.core_cs(core_cs),.pub(pub),.set_ov(set_ov),.set_loss(set_loss));
control_entrada entrada(.clk(clk_sys),.enabled(enabled),.state(state),.E(E),.T(T));
control_buzones buzones(.clk(clk_sys),.enabled(enabled),.tx_valid(tx_valid),.rx_ready(rx_ready),.ld_a(ld_a),.pub(pub),.full(full),.rx_valid(rx_valid),.tx_ready(tx_ready),.ld_p(ld_p),.space(space));
reg_diagnostico diagnostico(.clk(clk_sys),.enabled(enabled),.set_ov(set_ov),.set_loss(set_loss),.overflow(overflow),.frame_loss(frame_loss));

// TX: reservar la palabra y la presencia que existían antes de la misma bajada.
reg_pending buzon_tx(.clk(clk_sys),.clear(clear_local),.load(ld_p),.d(tx_data),.q(pending));
reg_active_word palabra_activa(.clk(clk_sys),.clear(clear_local),.load(ld_a),.d(pending),.q(active_word));
reg_header_tx cabecera_tx(.clk(clk_sys),.clear(clear_local),.load(ld_a),.d(full),.q(header_tx));
control_tx ctl_tx(.clk(clk_sys),.core_cs(core_cs),.T(T),.state(state),.ld_t(ld_t),.sh_t(sh_t),.tx_active(tx_active));
reg_tx_shift desplaza_tx(.clk(clk_sys),.clear(clear_core),.load(ld_t),.shift(sh_t),.d(active_word),.q(tx_shift));
puerta_tx puerta(.core_cs(core_cs),.tx_active(tx_active),.msb(tx_shift[31]),.core_tx(core_tx));
mux_datos mux(.show_body(show_body),.header_tx(header_tx),.core_tx(core_tx),.data_out(data_out));

// RX: se registra la muestra antes del desplazamiento. WORD escribe ambos registros.
reg_header_rx cabecera_rx(.clk(clk_sys),.clear(clear_local),.load(ld_h),.d(di_sync),.q(header_rx));
reg_core_rx muestra(.clk(clk_sys),.clear(clear_core),.load(ld_bit),.d(di_sync),.q(core_rx));
control_rx ctl_rx(.clk(clk_sys),.core_cs(core_cs),.E(E),.state(state),.sh_r(sh_r),.fin_r(fin_r),.ultimo(ultimo),.bit_count(bit_count));
rx_siguiente concatena(.rx_shift(rx_shift),.core_rx(core_rx),.siguiente(siguiente));
reg_rx_shift desplaza_rx(.clk(clk_sys),.clear(clear_core),.load(sh_r),.d(siguiente),.q(rx_shift));
reg_core_word palabra_completa(.clk(clk_sys),.clear(clear_core),.load(fin_r),.d(siguiente),.q(core_word));
reg_rx_data buzon_rx(.clk(clk_sys),.clear(clear_local),.load(pub),.d(core_word),.q(rx_data));
endmodule
`default_nettype wire
