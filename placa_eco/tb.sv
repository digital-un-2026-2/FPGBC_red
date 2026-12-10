`timescale 1ns/1ps
module tb;
parameter DIV_BITS=8;
localparam integer T=25*(1<<DIV_BITS);
reg clk40=0,reset_n=0,si=0;
always #12.5 clk40=~clk40;
wire sc,so,oe;
`ifdef REFERENCE_TX
link32_tx #(.DIV_BITS(DIV_BITS)) dut(clk40,reset_n,sc,so,oe);
`else
eco_modular #(.DIV_BITS(DIV_BITS)) dut(clk40,reset_n,si,sc,so,oe);
`endif
time fall=0,rise;
reg [32:0] expected=0;
integer frames=0, echoes=0, n;
task frame(input [32:0] incoming);
 reg [32:0] observed; integer k;
 begin
 for(k=32;k>=0;k=k-1) begin
   @(posedge sc); rise=$time;
   if(fall && rise-fall!=(k==32?192:24)*T) $fatal(1,"low/gap timing");
   si=incoming[k];
   @(negedge sc); fall=$time;
   if(fall-rise!=24*T || oe!==1 || $isunknown(so)) $fatal(1,"invalid SC/SO/OE");
   observed[k]=so;
 end
 if(observed[32]!==expected[32] || (expected[32] && observed[31:0]!==expected[31:0]))
    $fatal(1,"frame %0d expected %h observed %h",frames,expected,observed);
 if(expected[32]) begin echoes=echoes+1; $display("frame %0d echo %08h",frames,observed[31:0]);end
 frames=frames+1;expected=incoming;
 end
endtask
task restart;
 begin
 reset_n=0;si=0;repeat(16*(1<<DIV_BITS)) @(negedge clk40);
 if(oe!==0 || sc!==1'bz || so!==1'bz) $fatal(1,"reset isolation");
 fall=0;expected=0;reset_n=1;@(posedge oe);
 end
endtask
initial begin
 restart;
 for(n=0;n<10;n=n+1) frame({1'b1,(32'h9e3779b9*n)});
 repeat(24) frame({1'b0,32'hdeadbeef}); // peer pauses; host keeps polling
 frame({1'b1,32'hffffffff});frame(0);
 // Abort a present frame after its header and seven payload bits.
 si=1;repeat(8) @(negedge sc); #(T*2);restart;
 frame({1'b1,32'h80000001});frame(0);frame(0);
 if(echoes!=12) $fatal(1,"echo count");
 $display("PASS DIV_BITS=%0d frames=%0d echoes=%0d pause/resume + mid-frame reset",DIV_BITS,frames,echoes);$finish;
end
initial begin #(T*100000);$fatal(1,"timeout");end
endmodule
