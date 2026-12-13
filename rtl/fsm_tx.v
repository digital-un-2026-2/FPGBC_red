`timescale 1ns/1ps
`default_nettype none
// Maquina de estados de ENVIO. Cambia de estado en la SUBIDA. Salidas Moore.
module fsm_tx (
    input  wire clk, rst,
    input  wire tx_valid, fin_bit, ultimo,
    output wire cuenta, cargar, desplazar, en_inicio, en_datos
);
localparam [2:0] REPOSO    = 3'd0,  // linea en 1, espera un byte
                 CARGAR    = 3'd1,  // toma el byte
                 INICIO    = 3'd2,  // bit de inicio: 0
                 DATOS     = 3'd3,  // un bit de datos, primero el menos significativo
                 DESPLAZAR = 3'd4,  // prepara el bit siguiente
                 FIN       = 3'd5;  // bit de fin: 1
reg [2:0] estado, siguiente;

always @(posedge clk)
    if (rst) estado <= REPOSO;
    else     estado <= siguiente;

always @* begin
    siguiente = estado;
    case (estado)
        REPOSO:    if (tx_valid) siguiente = CARGAR;
        CARGAR:    siguiente = INICIO;
        INICIO:    if (fin_bit) siguiente = DATOS;
        DATOS:     if (fin_bit) siguiente = DESPLAZAR;
        DESPLAZAR: siguiente = ultimo ? FIN : DATOS;
        FIN:       if (fin_bit) siguiente = REPOSO;
        default:   siguiente = REPOSO;
    endcase
end

assign cargar    = (estado == CARGAR);
assign desplazar = (estado == DESPLAZAR);
assign en_inicio = (estado == INICIO);
assign en_datos  = (estado == DATOS) || (estado == DESPLAZAR);
assign cuenta    = en_inicio || en_datos || (estado == FIN);
endmodule
`default_nettype wire
