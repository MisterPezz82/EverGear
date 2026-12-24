module tb(input clk,reset,clear,sync,input [7:0] pad,input [13:0] address,input ack,output [15:0] data,
  output ready,output [6:0] overlays,output bands,output swaps,output [15:0] frames,dropped,output [15:0] a,output signed [15:0] left,
  output probe,stall,output [8:0] line,output [4:0] probe_index,output pal_wr,output [4:0] pal_a,output [11:0] pal_d);
  assign pal_wr=pw; assign pal_a=pa; assign pal_d=pd;
  reg [7:0] rom[0:65535],ram[0:8191];
  initial $readmemh("rom.hex",rom);
  wire [7:0] d;wire [21:0] ra;wire rw,cs,cw,pix,tall,pw;wire [14:0] ca;wire [8:0] x,y;
  wire [4:0] index,pa;wire [11:0] pd;wire [15:0] right;
  always @(posedge clk) if(rw) ram[a[12:0]]<=d;
  assign probe=pix && x>=49 && x<=208 && y>=24 && y<168; assign probe_index=index;
  // The game is read through the same block as on the board, from memory that takes 93 ns to answer.
  wire [20:0] word; wire ce_n; wire [7:0] q; reg [20:0] last=0; reg [2:0] settle=0;
  always @(posedge clk) begin last<=word; settle<=(ce_n || last!=word)?3'd0:settle+(settle!=7); end
  wire [15:0] chip=(!ce_n && settle>=4 && last==word)?{rom[{word[14:0],1'b0}],rom[{word[14:0],1'b1}]}:16'hdead;
  gg_rom fetch(.clk(clk),.reset(reset),.a(ra),.q(q),.word(word),.ce_n(ce_n),.mem_q(chip));
  assign line=y;
  gg_sync lock(.clk(clk),.reset(clear),.sync(sync),.tall(tall),.y(y),.stall(stall));
  gg_machine core(.clk(clk),.reset(reset),.codemasters(1'b0),.turbo(1'b0),.stall(stall),.page_mask(8'd3),.pad(pad),.a(a),.dout(d),
   .rom_addr(ra),.rom_q(q),.ram_wr(rw),.ram_q(ram[a[12:0]]),.cart_sel(cs),.cart_wr(cw),
   .cart_addr(ca),.cart_q(8'hff),.pix(pix),.x(x),.y(y),.tall(tall),.index(index),
   .pal_wr(pw),.pal_a(pa),.pal_d(pd),.left(left),.right(right));
  gg_frame capture(.clk(clk),.reset(reset),.pix(pix),.x(x),.y(y),.tall(tall),.index(index),
   .pal_wr(pw),.pal_a(pa),.pal_d(pd),.release_buf(ack),.address(address),.data(data),.overlays(overlays),.bands(bands),.swaps(swaps),
   .ready(ready),.frames(frames),.dropped(dropped));
endmodule
