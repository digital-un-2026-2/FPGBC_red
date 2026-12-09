`timescale 1ns/1ps
// Casos donde el software y el enlace escriben durante la misma bajada.
module tb_buzon;
reg clk=0,en=0,send=0,pop=0,reserva=0,pub=0; always #5 clk=~clk;
reg [31:0] dato=0, palabra=0;
wire full,valid,ready,ld_p,space,header;wire [31:0] pending,activa,rx;
control_buzones control(clk,en,send,pop,reserva,pub,full,valid,ready,ld_p,space);
reg_header_tx ht(clk,!en,reserva,full,header);
reg_pending pe(clk,!en,ld_p,dato,pending);
reg_active_word aw(clk,!en,reserva,pending,activa);
reg_rx_data rd(clk,!en,pub,palabra,rx);
task tick;begin @(negedge clk);#1;end endtask
initial begin
 tick;en=1;reserva=1;send=1;dato=32'hcafebabe;tick;
 if({full,header}!==2'b10 || pending!==dato)$fatal(1,"nueva TX perdida o anunciada prematuramente");
 send=0;reserva=0;tick;reserva=1;tick;
 if({full,header}!==2'b01 || activa!==dato)$fatal(1,"reserva atomica incorrecta");
 palabra=32'h4567;pub=1;tick;palabra=0;pop=1;tick;
 if(valid!==1'b1 || rx!==0)$fatal(1,"POP borro la nueva publicacion");
 pub=0;tick;if(valid!==0)$fatal(1,"POP no vacio");
 $display("PASS: SEND + reserva vacia, reserva ocupada, POP + PUB");$finish;
end
endmodule
