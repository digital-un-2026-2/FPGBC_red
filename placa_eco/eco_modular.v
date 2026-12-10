`timescale 1ns/1ps
module eco_modular #(parameter DIV_BITS=8)(input wire clk40,reset_n,si, output wire sc,so,oe);
 reg [DIV_BITS-1:0] divider=0;
 always @(posedge clk40) divider<=divider+1'b1;
 wire core=divider[DIV_BITS-1];
 reg [7:0] release_pipe=0;
 always @(posedge core or negedge reset_n)
   if(!reset_n) release_pipe<=0; else release_pipe<={release_pipe[6:0],1'b1};
 wire [31:0] word; wire valid,ready,clk_out,data_out,sc_en,data_en;
 link32_top host(.clk_sys(core),.rst(!release_pipe[7]),.grant(2'b01),.sc_in(1'b0),.data_in(si),
  .sc_out(clk_out),.sc_oe(sc_en),.data_out(data_out),.data_oe(data_en),
  .tx_data(word),.tx_valid(valid),.tx_ready(ready),.rx_data(word),.rx_valid(valid),.rx_ready(ready),.overflow(),.frame_loss());
 assign sc=sc_en?clk_out:1'bz;
 assign so=data_en?data_out:1'bz;
 assign oe=sc_en;
endmodule
