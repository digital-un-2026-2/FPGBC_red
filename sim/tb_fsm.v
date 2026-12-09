`timescale 1ns/1ps
// Prueba dirigida de la MC (sin simular el enlace físico).
module tb_fsm;
reg clk=0,en=0,R=0,F=0,quiet=0,gap=0,tx=1,rx=1,ultimo=0,space=1;
always #5 clk=~clk;
wire [3:0] state; wire E,T;
control_entrada ent(clk,en,state,E,T);
maquina_estados dut(.clk(clk),.enabled(en),.R(R),.F(F),.quiet(quiet),.low_gap(gap),.header_tx(tx),.header_rx(rx),.ultimo(ultimo),.space(space),.E(E),.state(state));
reg [14:0] visitados=0;
task paso(input [3:0] codigo,input [319:0] nombre);
begin
 @(posedge clk); #1;
 if(state!==codigo || dut.state_name!==nombre) $fatal(1,"Estado: esperado %0s, obtenido %0s (%h)",nombre,dut.state_name,state);
 visitados[codigo]=1;
end endtask
integer k;
initial begin
 if($test$plusargs("ondas"))begin $dumpfile("fsm.vcd");$dumpvars(0,tb_fsm);end
 paso(0,"INICIO"); en=1;
 for(k=0;k<2;k=k+1)begin
  ultimo=0;space=(k==0);gap=1;paso(0,"INICIO");gap=0;R=1;paso(1,"HDR_TX");R=0;
  paso(2,"CHECK_FULL");paso(3,"CLEAR_FULL");F=1;paso(4,"HDR_RX");F=0;R=1;paso(5,"INIT_BODY");R=0;
  paso(6,"BIT_RX");F=1;paso(7,"CHECK_LAST");F=0;paso(8,"NEXT_BIT");R=1;paso(6,"BIT_RX");R=0;
  F=1;paso(7,"CHECK_LAST");F=0;ultimo=1;paso(9,"WORD_RX");paso(10,"CHECK_HDR");paso(11,"CHECK_FREE");
  if(space) paso(12,"STORE");else paso(13,"OVERFLOW");
  paso(14,"END_FRAME");gap=1;paso(0,"INICIO");gap=0;
 end
 if(visitados!==15'h7fff)$fatal(1,"Cobertura incompleta");
 $display("PASS: los 15 nombres coinciden con el estado registrado");$finish;
end
endmodule
