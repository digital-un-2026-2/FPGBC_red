`timescale 1ns/1ps
module tb_link32;
reg ca=0, cb=0, rst=1, cut=0,va=0,vb=0,pa=0,pb=0; always #5 ca=~ca; initial begin #2; forever #5.5 cb=~cb; end
reg [31:0] ta=0,tb=0; wire [31:0] ra,rb; wire sa,da,db,qa,qb,fa,fb,oa,ob,la,lb,oea,oeb,dea,deb;
link32_top host(ca,rst,2'b01,1'b0,db,sa,oea,da,dea,ta,va,qa,ra,fa,pa,oa,la);
link32_top guest(cb,rst,2'b10,cut?1'b0:sa,da,,oeb,db,deb,tb,vb,qb,rb,fb,pb,ob,lb);
task send_ab(input [31:0] a,input [31:0] b); begin
 fork begin wait(qa); @(posedge ca); #1; ta=a; va=1; @(posedge ca); #1; va=0; end
 begin wait(qb); @(posedge cb); #1; tb=b; vb=1; @(posedge cb); #1; vb=0; end join
end endtask
task expect_ab(input [31:0] a,input [31:0] b); begin wait(fa && fb); #1; if(ra!==b || rb!==a)$fatal(1,"RX inesperado H=%h G=%h",ra,rb);end endtask
task pop_ab;begin fork begin @(posedge ca);#1;pa=1;@(posedge ca);#1;pa=0;end begin @(posedge cb);#1;pb=1;@(posedge cb);#1;pb=0;end join if(fa||fb)$fatal(1,"POP no libera RX");end endtask
// Marcador independiente: una palabra completa exige exactamente 32 capturas y 31 shifts TX.
integer captures=0, shifts=0, checked=0; reg [14:0] visited=0;
always @(negedge ca) if(!rst) begin
 visited[host.state]=1'b1;
 if(host.ld_t) begin captures=0;shifts=0;end
 if(host.sh_t) shifts=shifts+1;
 if(host.sh_r) captures=captures+1;
 if(host.fin_r) begin
  if(captures!=32 || shifts!=31 || !host.sh_r || host.bit_count!==5'd31)$fatal(1,"cuenta terminal");
  checked=checked+1;
 end
end
initial begin
 if($test$plusargs("ondas"))begin $dumpfile("link32.vcd");$dumpvars(0,tb_link32);end
 #76;rst=0;#2;if({oea,oeb,dea,deb}!==4'b1011)$fatal(1,"roles / OE incorrectos");
 send_ab(32'h81234567,32'h6bc2f981);expect_ab(32'h81234567,32'h6bc2f981);pop_ab;
 send_ab(32'h0,32'hffffffff);expect_ab(32'h0,32'hffffffff);
 send_ab(32'h55555555,32'haaaaaaaa);wait(oa && ob);expect_ab(32'h0,32'hffffffff);pop_ab;
 repeat(2)begin repeat(33)@(posedge sa);end
 if(fa || fb || la || lb)$fatal(1,"poll vacío o falsa pérdida");
 repeat(4)@(posedge sa);cut=1;wait(lb);if(fb)$fatal(1,"publicación parcial");
 // Restaurar en la siguiente pausa física. Sin reset, debe recuperar la alineación.
 @(posedge host.reloj_cable.pausa);cut=0;
 send_ab(32'h80000001,32'h7ffffffe);expect_ab(32'h80000001,32'h7ffffffe);
 if(!lb)$fatal(1,"frame_loss no quedo retenido");pop_ab;
 rst=1;#100;cut=0;rst=0;send_ab(32'h1,32'h80000000);expect_ab(32'h1,32'h80000000);
 if(visited!==15'h7fff || checked<5)$fatal(1,"cobertura: estados=%h palabras=%0d",visited,checked);
 $display("Estados visitados=%h; finales de palabra comprobados=%0d",visited,checked);
 if(oa||ob||la||lb)$fatal(1,"flags tras reset");$display("PASS: full-duplex, cero válido, overflow, POP, polls vacíos, corte de SC, reset y nueva trama");$finish;
end
initial begin #1000000;$fatal(1,"timeout: intercambio incompleto");end
endmodule
