`timescale 1ns/1ps
`default_nettype none
// UART 8N1 para el cable Link. Este archivo solo conecta modulos.
// Las maquinas de estados cambian en la SUBIDA de clk; el datapath trabaja en la BAJADA.
// DIV = ciclos de clk por bit (40 MHz / 38400 = 1042).
module uart_top #(parameter integer DIV = 1042) (
    input  wire       clk, rst,
    // Cable
    input  wire       rx,
    output wire       tx,
    // Envio: tx_ready dura un ciclo cuando se toma tx_data
    input  wire [7:0] tx_data,
    input  wire       tx_valid,
    output wire       tx_ready,
    // Recepcion: rx_valid dura un ciclo por cada byte
    output wire [7:0] rx_data,
    output wire       rx_valid,
    input  wire       rx_ready,
    // Errores: quedan en 1 hasta el reset
    output wire       desborde, error_trama
);
// ---------------------------------------------------------------- envio
wire t_cuenta, t_cargar, t_desplazar, t_inicio, t_datos, t_fin_bit, t_ultimo, t_bit;

fsm_tx control_tx (.clk(clk), .rst(rst), .tx_valid(tx_valid), .fin_bit(t_fin_bit), .ultimo(t_ultimo),
    .cuenta(t_cuenta), .cargar(t_cargar), .desplazar(t_desplazar), .en_inicio(t_inicio), .en_datos(t_datos));
gen_baud #(.DIV(DIV)) baud_tx (.clk(clk), .habilita(t_cuenta), .fin_bit(t_fin_bit), .medio_bit());
contador_bits bits_tx (.clk(clk), .limpiar(t_cargar), .contar(t_desplazar), .ultimo(t_ultimo));
shift_tx registro_tx (.clk(clk), .cargar(t_cargar), .desplazar(t_desplazar), .d(tx_data), .bit_actual(t_bit));
salida_tx linea_tx (.clk(clk), .rst(rst), .en_inicio(t_inicio), .en_datos(t_datos), .bit_actual(t_bit), .tx(tx));
assign tx_ready = t_cargar;

// ------------------------------------------------------------ recepcion
wire r_linea, r_cuenta, r_limpiar, r_desplazar, r_error, r_medio, r_ultimo;

sincronizador entrada_rx (.clk(clk), .rst(rst), .d(rx), .q(r_linea));
fsm_rx control_rx (.clk(clk), .rst(rst), .linea(r_linea), .medio_bit(r_medio), .ultimo(r_ultimo),
    .cuenta(r_cuenta), .limpiar(r_limpiar), .desplazar(r_desplazar), .entregar(rx_valid), .error(r_error));
gen_baud #(.DIV(DIV)) baud_rx (.clk(clk), .habilita(r_cuenta), .fin_bit(), .medio_bit(r_medio));
contador_bits bits_rx (.clk(clk), .limpiar(r_limpiar), .contar(r_desplazar), .ultimo(r_ultimo));
shift_rx registro_rx (.clk(clk), .desplazar(r_desplazar), .d(r_linea), .q(rx_data));

reg_error guarda_desborde (.clk(clk), .rst(rst), .poner(rx_valid & ~rx_ready), .q(desborde));
reg_error guarda_trama    (.clk(clk), .rst(rst), .poner(r_error), .q(error_trama));
endmodule
`default_nettype wire
