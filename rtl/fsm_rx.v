`timescale 1ns/1ps
`default_nettype none
// Maquina de estados de RECEPCION. Cambia de estado en la SUBIDA. Salidas Moore.
module fsm_rx (
    input  wire clk, rst,
    input  wire linea, medio_bit, ultimo,
    output wire cuenta, limpiar, desplazar, entregar, error
);
localparam [2:0] REPOSO   = 3'd0,  // espera que la linea baje
                 INICIO   = 3'd1,  // comprueba el bit de inicio en su centro
                 DATOS    = 3'd2,  // espera el centro del bit de datos
                 MUESTRA  = 3'd3,  // guarda el bit
                 FIN      = 3'd4,  // comprueba el bit de fin en su centro
                 ENTREGAR = 3'd5,  // byte correcto
                 ERROR    = 3'd6,  // faltó el bit de fin: descarta el byte
                 ESPERA   = 3'd7;  // espera que la linea vuelva a 1
reg [2:0] estado, siguiente;

always @(posedge clk)
    if (rst) estado <= REPOSO;
    else     estado <= siguiente;

always @* begin
    siguiente = estado;
    case (estado)
        REPOSO:   if (!linea) siguiente = INICIO;
        INICIO:   if (medio_bit) siguiente = linea ? REPOSO : DATOS;  // en 1 era solo ruido
        DATOS:    if (medio_bit) siguiente = MUESTRA;
        MUESTRA:  siguiente = ultimo ? FIN : DATOS;
        FIN:      if (medio_bit) siguiente = linea ? ENTREGAR : ERROR;
        ENTREGAR: siguiente = REPOSO;
        ERROR:    siguiente = ESPERA;
        ESPERA:   if (linea) siguiente = REPOSO;
        default:  siguiente = REPOSO;
    endcase
end

assign limpiar   = (estado == REPOSO);
assign desplazar = (estado == MUESTRA);
assign entregar  = (estado == ENTREGAR);
assign error     = (estado == ERROR);
assign cuenta    = (estado == INICIO) || (estado == DATOS) || (estado == MUESTRA) || (estado == FIN);
endmodule
`default_nettype wire
