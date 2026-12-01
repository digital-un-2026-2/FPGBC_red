`timescale 1ns/1ps
module link32_tx #(parameter DIV_BITS=8)(input wire clk40,reset_n, output wire sc,so,oe);
 reg [DIV_BITS-1:0] divider=0;
 always @(posedge clk40) divider<=divider+1'b1;
 wire core=divider[DIV_BITS-1];
 reg [7:0] release_pipe=0;
 always @(posedge core or negedge reset_n)
   if(!reset_n) release_pipe<=0; else release_pipe<={release_pipe[6:0],1'b1};
 wire rst=!release_pipe[7];
 reg [3:0] count; wire ready,clk_out,data_out,sc_en,data_en;
 always @(posedge core) if(rst) count<=0; else if(count<10 && ready) count<=count+1'b1;
 sala_transport host(.clk_sys(core),.rst(rst),.grant(2'b01),.sc_in(1'b0),.data_in(1'b0),
  .sc_out(clk_out),.sc_oe(sc_en),.data_out(data_out),.data_oe(data_en),
  .tx_data(32'h12345678),.tx_valid(count<10),.tx_ready(ready),
  .rx_data(),.rx_valid(),.rx_ready(1'b1),.overflow(),.frame_loss());
 assign sc=sc_en?clk_out:1'bz;
 assign so=data_en?data_out:1'bz;
 assign oe=sc_en;
endmodule
