`timescale 1ns/1ps
`default_nettype none
// Antirrebote del SC recibido: el nivel cambia solo tras FILTRO muestras iguales seguidas.
// Evita contar como pulsos los rebotes de flanco del cable y del TXS0101. FILTRO=0: sin filtro.
module filtro_sc #(
    parameter integer FILTRO=0
) (
    input wire clk, enabled, d, output wire q
);
generate if (FILTRO == 0) begin : directo
    assign q = d;
end else begin : filtra
    (* ASYNC_REG="TRUE" *) reg [1:0] ff;
    reg nivel;
    reg [$clog2(FILTRO+1)-1:0] cuenta;
    always @(negedge clk) begin
        if (!enabled) begin ff<=0; nivel<=0; cuenta<=0; end
        else begin
            ff<={ff[0],d};
            if (ff[1]==nivel) cuenta<=0;
            else if (cuenta==FILTRO-1) begin nivel<=ff[1]; cuenta<=0; end
            else cuenta<=cuenta+1'b1;
        end
    end
    assign q = nivel;
end endgenerate
endmodule
`default_nettype wire
