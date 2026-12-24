module tbg(input clk,reset,codies,input [7:0] mask,input [7:0] pad,input [13:0] address,input ack,output [15:0] data,
  output ready,output [6:0] overlays,output bands,output swaps,output [15:0] frames,dropped,output [15:0] a,output signed [15:0] left,
  output pal_wr,output [4:0] pal_a,output [11:0] pal_d,output probe,output [4:0] probe_index);
  reg [7:0] rom[0:1048575],ram[0:8191],bat[0:32767];
  integer f,n; string name;
  initial begin void'($value$plusargs("rom=%s",name)); f=$fopen(name,"rb"); n=$fread(rom,f); $fclose(f); end
  wire [7:0] d;wire [21:0] ra;wire rw,cs,cw,pix,tall,pw;wire [14:0] ca;wire [8:0] x,y;
  wire [4:0] index,pa;wire [11:0] pd;wire [15:0] right;
  always @(posedge clk) if(we && rw) ram[a[12:0]]<=d;
  // Cartridge RAM is what the EverDrive saves. A sum of every write shows whether two runs would save the same thing.
  integer saves=0; reg [31:0] save_sum=0; reg cwq=0;
  always @(posedge clk) begin cwq<=we&&cw; if(we && cw) bat[ca]<=d;
    if(we && cw && !cwq) begin saves<=saves+1; save_sum<=(save_sum<<5)+save_sum+{9'd0,ca,d}; end end
  final $display("save: writes %0d sum %h",saves,save_sum);
  assign pal_wr=pw; assign pal_a=pa; assign pal_d=pd;
  assign probe=pix && x>=49 && x<=208 && y>=24 && y<168; assign probe_index=index;
  // Pseudo-static RAM: 93 ns to answer, and it loses data when selected for over 8 us.
  // With +hold it is wired as in 0.5, always selected. With +ideal it is perfect memory.
  // Work RAM is written the way top.sv does it: a pulse on the fourth to seventh clock of the CPU's write.
  reg japan=0; initial japan=$test$plusargs("japan");
  reg turbo=0; initial turbo=$test$plusargs("turbo");
  reg [3:0] wph=0; reg we=0; reg [7:0] wl=0; integer short_wr=999,min_a=999,ac=0,late=0; reg [15:0] pa_=0; reg rwq=0;
  always @(posedge clk) begin
    if(!(rw||cw)) wph<=0; else if(wph!=15) wph<=wph+1'b1; we<=(rw||cw) && wph>=2 && wph<6;
    if(we && !(rw||cw)) late<=late+1; // the write ended under the pulse
    rwq<=rw||cw; if(rw||cw) wl<=wl+1'b1; else begin if(rwq && wl<short_wr) short_wr<=wl; wl<=0; end
    pa_<=a; if(a!=pa_) begin if(!reset && ac<min_a && ac>0) min_a<=ac; ac<=1; end else ac<=ac+1;
  end
  final $display("cpu: shortest write %0d clocks, pulses cut short %0d, shortest address %0d clocks",short_wr,late,min_a);
  // The refresh lock drops a clock now and then. +stall drops one in every 1024, as it does at most when in step.
  reg stall=0,drops=0; reg [9:0] dc=0; initial drops=$test$plusargs("stall"); always @(posedge clk) begin dc<=dc+1'b1; stall<=drops && dc==0; end
  reg hold=0,ideal=0; initial begin hold=$test$plusargs("hold"); ideal=$test$plusargs("ideal"); end
  wire [20:0] rw_word; wire rce; wire [7:0] fetched;
  wire [20:0] chip_a=hold?ra[21:1]:rw_word; wire chip_ce_n=hold?1'b0:rce;
  reg [20:0] last_a=0; reg [15:0] low=0,settle=0; reg [31:0] rnd=32'h1234567; integer decayed=0,longest=0;
  wire [15:0] chip_q=(!chip_ce_n && (hold || (settle>=4 && last_a==chip_a)))?{rom[{chip_a[18:0],1'b0}],rom[{chip_a[18:0],1'b1}]}:16'hdead;
  gg_rom fetch(.clk(clk),.reset(reset),.a(ra),.q(fetched),.word(rw_word),.ce_n(rce),.mem_q(chip_q));
  always @(posedge clk) begin
    last_a<=chip_a; settle<=(chip_ce_n || last_a!=chip_a)?16'd0:settle+(settle!=16'hffff);
    low<=chip_ce_n?16'd0:low+(low!=16'hffff); if(low>longest) longest<=low;
    rnd<={rnd[30:0],rnd[31]^rnd[21]^rnd[1]^rnd[0]};
    if(!reset && !ideal && low>343 && rnd[17:0]==0) begin rom[rnd[31:13]&{mask[4:0],14'h3fff}]<=rom[rnd[31:13]&{mask[4:0],14'h3fff}]^(8'd1<<rnd[12:10]); decayed<=decayed+1; end
  end
  final $display("chip: longest select %0d clocks, bits decayed %0d",longest,decayed);
  wire [7:0] rom_now=ideal?rom[ra[19:0]]:hold?(ra[0]?chip_q[7:0]:chip_q[15:8]):fetched;
  gg_machine core(.clk(clk),.reset(reset),.codemasters(codies),.turbo(turbo),.japan(japan),.stall(stall),.page_mask(mask),.pad(pad),.a(a),.dout(d),
   .rom_addr(ra),.rom_q(rom_now),.ram_wr(rw),.ram_q(ram[a[12:0]]),.cart_sel(cs),.cart_wr(cw),
   .cart_addr(ca),.cart_q(bat[ca]),.pix(pix),.x(x),.y(y),.tall(tall),.index(index),
   .pal_wr(pw),.pal_a(pa),.pal_d(pd),.left(left),.right(right));
  gg_frame capture(.clk(clk),.reset(reset),.pix(pix),.x(x),.y(y),.tall(tall),.index(index),
   .pal_wr(pw),.pal_a(pa),.pal_d(pd),.release_buf(ack),.address(address),.data(data),.overlays(overlays),.bands(bands),.swaps(swaps),
   .ready(ready),.frames(frames),.dropped(dropped));
  // +events=N prints each change of colour partway down a picture from picture N on.
  integer evf=999999; initial void'($value$plusargs("events=%d",evf));
  always @(posedge clk) if(capture.wr2 && !capture.wr3 && capture.changing && !capture.walking && capture.sq!=capture.matched && frames>=evf)
    $display("event %0d line %0d x %0d entry %0d %03x>%03x swap %0d more %0d zone %0d",frames,capture.py,x,capture.wa2,capture.sq,capture.matched,capture.sw,capture.more,capture.kc);
`include "usage.svh"
