// SPDX-License-Identifier: GPL-3.0-or-later
// Game Gear around the SMS_MiSTer Z80, VDP and PSG. Clock is 12x the CPU clock.
module gg_machine(input clk,reset,codemasters,turbo,japan,stall,input [7:0] page_mask,
    input [7:0] pad, // active high: start,0,2,1,right,left,down,up
    output [15:0] a,output [7:0] dout,
    output [21:0] rom_addr,input [7:0] rom_q,
    output ram_wr,input [7:0] ram_q,
    output cart_sel,cart_wr,output [14:0] cart_addr,input [7:0] cart_q,
    output pix,output [8:0] x,y,output tall,output [4:0] index,
    output pal_wr,output [4:0] pal_a,output [11:0] pal_d,
    output signed [15:0] left,right);
    // Same pixel/CPU phase relation as upstream, on a 24-clock cycle.
    reg [4:0] phase=0;
    reg ce_vdp=0,ce_pix=0,ce_cpu=0;
    always @(posedge clk) begin
        // A stalled clock lengthens the current step by one, for everything in the machine alike.
        if(!stall) phase<=phase==23?5'd0:phase+1'b1;
        ce_vdp<=!stall && phase[1:0]==0;
        ce_pix<=!stall && phase[2:0]==0;
        ce_cpu<=!stall && (phase==4 || phase==16);
    end
    // Turbo is upstream's "Z80 Speed": the CPU steps on every pixel, 1.5 times as often. The PSG keeps its own clock.
    wire ce_z80=turbo?ce_pix:ce_cpu;
    assign pix=ce_pix;
    wire m1_n,mreq_n,iorq_n,rd_n,wr_n,irq_n;
    wire [7:0] vdp_q;
    reg [7:0] di,io_q;
    T80s #(.Mode(0),.T2Write(0),.IOWait(1)) cpu(.RESET_n(!reset),.CLK(clk),.CEN(ce_z80),
        .WAIT_n(1'b1),.INT_n(irq_n),.NMI_n(1'b1),.BUSRQ_n(1'b1),.OUT0(1'b0),
        .M1_n(m1_n),.MREQ_n(mreq_n),.IORQ_n(iorq_n),.RD_n(rd_n),.WR_n(wr_n),
        .A(a),.DI(di),.DO(dout),.DIRSet(1'b0),.DIR(230'd0));
    wire io=!iorq_n && m1_n;
    wire mem_wr=!mreq_n && !wr_n;
    gg_mapper map(.clk(clk),.reset(reset),.codemasters(codemasters),.page_mask(page_mask),
        .a(a),.d(dout),.wr(mem_wr),.rom_addr(rom_addr),.cart_ram(cart_sel),.cart_addr(cart_addr));
    assign ram_wr=mem_wr && a[15:14]==2'b11;
    assign cart_wr=mem_wr && cart_sel;
    wire vdp_rd_n=!(io && !rd_n && (a[7]^a[6]));
    wire vdp_wr_n=!(io && !wr_n && a[7:6]==2'b10);
    wire psg_wr_n=!(io && !wr_n && a[7:6]==2'b01);
    // Handheld registers. The link port reads as disconnected.
    reg [7:0] pdr,ddr,txd,stereo;
    reg [4:0] sctrl;
    always @(posedge clk)
        if(reset) begin pdr<=8'h7f;ddr<=8'hff;txd<=0;sctrl<=0;stereo<=8'hff; end
        else if(io && !wr_n && a[7:3]==0) case(a[2:0])
            1:pdr<=dout; 2:ddr<=dout; 3:txd<=dout; 5:sctrl<=dout[7:3]; 6:stereo<=dout;
            default:;
        endcase
    always @(posedge clk)
        if(a[7:6]==2'b11) io_q<=a[0]?8'hff:{2'b11,~pad[5:0]};
        else case(a[5:0])
            0:io_q<={!pad[7],!japan,6'b000000}; // Start, sold outside Japan, 60 Hz
            1:io_q<={pdr[7],ddr[6:0]|pdr[6:0]};
            2:io_q<=ddr;
            3:io_q<=txd;
            5:io_q<={sctrl,3'b000};
            default:io_q<=8'hff;
        endcase
    always @* if(!iorq_n) di=(a[7]^a[6])?vdp_q:io_q;
        else if(a[15:14]==2'b11) di=ram_q;
        else if(cart_sel) di=cart_q;
        else di=rom_q;
    wire m1,m2,m3,m4;
    wire [7:0] vcounter;
    assign tall=m1;
    video timing(.clk(clk),.ce_pix(ce_pix),.pal(1'b0),.border(1'b0),.ggres(1'b1),
        .mask_column(1'b0),.cut_mask(1'b0),.smode_M1(m1),.smode_M2(m2),.smode_M3(m3),.smode_M4(m4),
        .video_state_in(22'd0),.video_state_set(1'b0),.x(x),.y(y),.vcounter_cpu(vcounter));
    vdp #(.MAX_SPPL(7)) graphics(.clk_sys(clk),.ce_vdp(ce_vdp),.ce_pix(ce_pix),.ce_sp(ce_vdp),
        .gg(1'b1),.ggres(1'b1),.se_bank(1'b0),.sp64(1'b0),.HL(1'b0),
        .mask_line_irq(1'b0),.capture_cpu_edges(1'b0),.legacy_ext_nt(1'b0),
        .RD_n(vdp_rd_n),.WR_n(vdp_wr_n),.IRQ_n(irq_n),.WR_direct(1'b0),.A_direct(6'd0),
        .A(a[7:0]),.D_in(dout),.D_out(vdp_q),.x(x),.y(y),.vcounter_cpu(vcounter),
        .pixel_index(index),.cram_wr(pal_wr),.cram_wr_a(pal_a),.cram_wr_d(pal_d),
        .palettemode(1'b0),.black_column(1'b0),.ysj_quirk(1'b0),
        .smode_M1(m1),.smode_M2(m2),.smode_M3(m3),.smode_M4(m4),.reset_n(!reset),
        .ss_regs_in(128'd0),.ss_regs_set(1'b0),.ss_cram_wr(1'b0),.ss_cram_A(5'd0),.ss_cram_D(12'd0),
        .ss_vram_en(1'b0),.ss_vram_A(15'd0),.ss_vram_WE(1'b0),.ss_vram_WA(15'd0),.ss_vram_WD(8'd0));
    wire signed [10:0] l,r;
    jt89 psg(.rst(reset),.clk(clk),.clk_en(ce_cpu),.din(dout),.wr_n(psg_wr_n),.mux(stereo),
        .soundL(l),.soundR(r),.ss_set(1'b0),.ss_in(56'd0),.ss_ext_in(96'd0),
        .ss_ext_set(1'b0),.ss_div_in(4'd0));
    assign left={l,5'd0}; assign right={r,5'd0};
endmodule
