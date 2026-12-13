`timescale 1ns/1ps
`default_nettype none
// Dos UART con relojes distintos (A 40 MHz, B PPM mas lento) unidas como en el cable,
// y un emisor/receptor ideal, escrito con retardos, que no usa el RTL.
module tb_uart;
parameter integer DIV = 1042;
parameter real    DESVIO = 1.02;          // B es 2 % mas lento
localparam real   TA = 25.0, TB = 25.0*DESVIO, BIT = 25.0*DIV;
reg clk_a = 0, clk_b = 0, rst = 1;
always #(TA/2) clk_a = ~clk_a;
initial begin #7; forever #(TB/2) clk_b = ~clk_b; end

reg  [7:0] da = 0, db = 0; reg va = 0, vb = 0, lista = 1;
wire [7:0] qa, qb; wire ra, rb, na, nb, tx_a, tx_b, des_a, des_b, et_a, et_b;
reg  modo = 0, ideal = 1;                 // modo 1: A escucha al emisor ideal
wire rx_a = modo ? ideal : tx_b;
uart_top #(.DIV(DIV)) A (.clk(clk_a),.rst(rst),.rx(rx_a),.tx(tx_a),.tx_data(da),.tx_valid(va),.tx_ready(ra),
    .rx_data(qa),.rx_valid(na),.rx_ready(lista),.desborde(des_a),.error_trama(et_a));
uart_top #(.DIV(DIV)) B (.clk(clk_b),.rst(rst),.rx(tx_a),.tx(tx_b),.tx_data(db),.tx_valid(vb),.tx_ready(rb),
    .rx_data(qb),.rx_valid(nb),.rx_ready(1'b1),.desborde(des_b),.error_trama(et_b));

integer fallos = 0, ca = 0, cb = 0, ci = 0, i;
reg comparar = 1; reg [7:0] ultimo_a = 0;
task mal(input [8*40-1:0] t); begin fallos = fallos + 1; if (fallos < 15) $display("MAL %0s t=%0t", t, $time); end endtask
// A manda n, B manda ~n (los 256 valores, sin pausa)
always @(posedge clk_a) if (na) begin ultimo_a = qa; if (comparar && qa !== ~ca[7:0]) mal("A recibio otro byte"); ca = ca + 1; end
always @(posedge clk_b) if (nb) begin if (comparar && qb !== cb[7:0]) mal("B recibio otro byte"); cb = cb + 1; end

// Receptor ideal sobre tx_a: comprueba la forma 8N1 sin usar fsm_rx
reg [7:0] w; integer k;
always begin
    @(negedge tx_a); #(BIT/2);
    if (tx_a !== 0) mal("bit de inicio");
    for (k = 0; k < 8; k = k + 1) begin #(BIT); w[k] = tx_a; end
    #(BIT); if (tx_a !== 1) mal("bit de fin");
    if (comparar && w !== ci[7:0]) mal("forma de onda de A"); ci = ci + 1;
end
task emitir(input [7:0] d, input fin); integer j; begin
    ideal = 0; #(BIT); for (j = 0; j < 8; j = j + 1) begin ideal = d[j]; #(BIT); end ideal = fin; #(BIT); ideal = 1; end
endtask

`ifndef POST
// Regla de flancos: estados solo en la subida, datapath solo en la bajada
reg vigilar = 0;
always @(A.control_tx.estado or A.control_rx.estado) if (vigilar && clk_a !== 1) mal("estado fuera de la subida");
always @(A.baud_tx.cuenta or A.baud_rx.cuenta or A.bits_tx.bit_count or A.bits_rx.bit_count or A.registro_tx.q or A.registro_rx.q or tx_a or A.r_linea)
    if (vigilar && clk_a !== 0) mal("datapath fuera de la bajada");
initial #1000 vigilar = 1;
`endif

initial begin
    if ($test$plusargs("ondas")) begin $dumpfile("uart.vcd"); $dumpvars(0, tb_uart); end
    #500 @(posedge clk_a); #1 rst = 0;
    #2000;
    if (tx_a !== 1 || tx_b !== 1) mal("reposo debe ser 1");
    fork
        begin : envia_a integer x; for (x = 0; x < 256; x = x + 1) begin da = x; va = 1; @(posedge clk_a); while (!ra) @(posedge clk_a); #1; end va = 0; end
        begin : envia_b integer y; for (y = 0; y < 256; y = y + 1) begin db = ~y; vb = 1; @(posedge clk_b); while (!rb) @(posedge clk_b); #1; end vb = 0; end
    join
    #(BIT*12);
    if (ca != 256 || cb != 256 || ci != 256) mal("cantidad de bytes");
    if (des_a || des_b || et_a || et_b) mal("error sin motivo");
    $display("1. 256 bytes en cada sentido a la vez: A=%0d B=%0d forma=%0d", ca, cb, ci);

    comparar = 0; modo = 1; ca = 0; #(BIT);
    ideal = 0; #(BIT/4) ideal = 1; #(BIT*12);
    if (ca != 0 || et_a) mal("un pico se tomo como byte"); $display("2. pico corto ignorado");
    emitir(8'h5A, 1); #(BIT); if (ca != 1 || ultimo_a !== 8'h5A) mal("emisor ideal"); $display("3. byte de emisor ideal recibido");
    emitir(8'h33, 0); ideal = 0; #(BIT*30); if (ca != 1 || !et_a) mal("trama sin fin"); ideal = 1; #(BIT*2);
    emitir(8'hC4, 1); #(BIT); if (ca != 2 || ultimo_a !== 8'hC4) mal("recuperacion"); $display("4. trama mala descartada y recuperacion");
    lista = 0; emitir(8'h11, 1); #(BIT); if (!des_a) mal("desborde"); lista = 1; $display("5. desborde avisado");
    rst = 1; #200 @(posedge clk_a); #1 rst = 0; #200;
    if (des_a || et_a || tx_a !== 1) mal("reset"); emitir(8'h7E, 1); #(BIT); if (ultimo_a !== 8'h7E) mal("tras reset"); $display("6. reset correcto");
    if (fallos) $display("FALLA: %0d errores", fallos); else $display("PASA");
    $finish;
end
endmodule
`default_nettype wire
