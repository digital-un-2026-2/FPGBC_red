`timescale 1ns/1ps
module tb;
parameter DIV_BITS=8;
localparam integer T=25*(1<<DIV_BITS);
reg clk40=0,reset_n=0;always #12.5 clk40=~clk40;
wire sc,so,oe;
link32_tx #(.DIV_BITS(DIV_BITS)) dut(clk40,reset_n,sc,so,oe);
integer n,i; reg [32:0] bits; time rise,fall;
initial begin
 repeat(16*(1<<DIV_BITS)) @(negedge clk40);
 if(oe!==0 || sc!==1'bz || so!==1'bz) $fatal(1,"reset isolation");
 reset_n=1; @(posedge oe); fall=0;
 for(n=0;n<13;n=n+1) begin
   for(i=0;i<33;i=i+1) begin
     @(posedge sc); rise=$time;
     if(fall && rise-fall!=(i==0?192:24)*T) $fatal(1,"low/gap timing %0d",rise-fall);
     @(negedge sc); fall=$time;
     if(oe!==1 || fall-rise!=24*T || (so!==0 && so!==1)) $fatal(1,"invalid pad/pulse");
     bits={bits[31:0],so};
   end
   $display("frame %0d presence=%b payload=%08h",n,bits[32],bits[31:0]);
   if(n<10 && bits!=={1'b1,32'h12345678}) $fatal(1,"wrong valid word");
   if(n>=10 && bits[32]!==0) $fatal(1,"unexpected extra payload");
 end
 $display("PASS 10 valid + 3 empty, 33 falling edges each, timing verified DIV_BITS=%0d",DIV_BITS);$finish;
end
initial begin #(T*25000); $fatal(1,"timeout");end
endmodule
