// Derived board interface: krikzz/mega-ed-pub, SE example.

module top(
	
	inout  [15:0]MD_D,
	input  [23:1]MD_A,
	input  MD_ASn,
	input  MD_CASn,
	input  MD_CEHn,
	input  MD_CELn,
	input  MD_OEn,
	input  MD_WEHn,
	input  MD_WELn,
	input  MD_VCLK,
	input  MD_ECLK,
	input  MD_SRSTFn,
	output MD_CART,
	output MD_DTAKn,
	output MD_HRSTFn,
	output [3:0]MD_SMS,
	
	output MD_DDIR,
	output MD_DOEn,
	
	output MKEY_ACT,
	output MKEY_SET,
	
	output [21:0]PSR0_A,
	inout  [15:0]PSR0_D,
	output PSR0_OEn,
	output PSR0_WEn,
	output PSR0_LBn,
	output PSR0_UBn,
	output PSR0_CEn,
	
	output [21:0]PSR1_A,
	inout  [15:0]PSR1_D,
	output PSR1_OEn,
	output PSR1_WEn,
	output PSR1_LBn,
	output PSR1_UBn,
	output PSR1_CEn,
	
	output [17:0]SRM_A,
	inout  [15:0]SRM_D,
	output SRM_OEn,
	output SRM_WEn,
	output SRM_LBn,
	output SRM_UBn,
	output SRM_CEn,
	
	output [17:0]BRM_A,
	inout  [15:0]BRM_D,	
	output BRM_OEn,
	output BRM_WEn,
	output BRM_LBn,
	output BRM_UBn,
	
	inout  [9:0]FCI_IO,
	input  FCI_MOSI,
	input  FCI_SCK,
	output FCI_MISO,
	//input  DCLK,//shorted with FCI_SCK
	
	input  FPG_GPCK,
	inout  [4:0]FPG_GPIO,
	
	input  CLK,
	input  BTN,
	output LED_G,
	output LED_R,
	
	output DAC_MCLK, 
	output DAC_LRCK, 
	output DAC_SCLK, 
	output DAC_SDIN
	
);
    // Pin definitions and board-safe inactive levels follow Krikzz's SE mapper.
    assign FCI_IO=10'bzzzzzzzzzz;
    `ifdef EVERBOY_BROWSER
    assign FCI_IO[0]=1'b1;
    `else
    assign FCI_IO[2]=1'b1;
    assign FCI_MISO=1'bz;
    `endif
    assign FCI_IO[4]=1'b1;
    assign FCI_IO[6]=BTN;
    assign FPG_GPIO=5'bzzzzz;
    assign MD_SMS=4'bzzzz;
    assign MD_CART=1'b0;
    assign MD_DTAKn=1'bz;
    assign MKEY_ACT=1'b1;
    `ifdef EVERBOY_STARTUP_RESET
    assign MKEY_SET=1'b0;
    `else
    assign MKEY_SET=1'bz;
    `endif
    assign LED_G=1'bz;
    assign LED_R=1'bz;
    `ifdef EVERBOY_STARTUP_RESET
    // Hold the console in reset through mapper initialization.
    // At 50 MHz this 24-bit counter keeps reset asserted for about 336 ms.
    reg [23:0] hold_reset=0;
    reg [2:0] button=0, srst=0;
    always @(posedge CLK) srst<={srst[1:0],MD_SRSTFn};
    `ifdef EVERBOY_SE
    // SE clocks the hard reset counter on the falling edge. Drive only low.
    always @(negedge CLK) begin
    `else
    always @(posedge CLK) begin
    `endif
        button<={button[1:0],BTN};
        if (button[2:1]==2'b01) hold_reset<=0;
        else if (hold_reset!=1) hold_reset<=hold_reset-1'b1;
    end
    assign MD_HRSTFn=hold_reset!=1?1'b0:1'bz;
    wire console_reset=!srst[2] || hold_reset!=1;
    `else
    reg [23:0] button_reset_count=24'hffffff;
    reg old_button=0;
    always @(posedge CLK) begin
        old_button<=BTN;
        if(BTN && !old_button) button_reset_count<=24'd12500000;
        else if(button_reset_count!=0) button_reset_count<=button_reset_count-1'b1;
    end
    assign MD_HRSTFn=button_reset_count!=0?1'b0:1'bz;
    wire console_reset=!MD_SRSTFn || button_reset_count!=0;
    `endif
    assign FCI_MISO=1'bz;
    assign {PSR1_OEn,PSR1_CEn,PSR1_WEn,PSR1_LBn,PSR1_UBn}=5'h1f;
    assign PSR1_A=0;assign PSR1_D=16'hzzzz;
    wire [4:0] pllclk;wire locked;
    altpll #(.inclk0_input_frequency(20000),.clk0_multiply_by(55),.clk0_divide_by(64),
        .intended_device_family("Cyclone IV E"),.operation_mode("NORMAL"),
        .compensate_clock("CLK0"),.port_locked("PORT_USED"),.width_clock(5))
        pll(.inclk({1'b0,CLK}),.clk(pllclk),.locked(locked),.areset(1'b0),.pllena(1'b1),
            .pfdena(1'b1),.clkena(6'h3f),.extclkena(4'hf));
    wire pc=pllclk[0];
    reg [2:0] rst=7,write_hist=0;
    wire regs=MD_A[23:5]==19'h1f000;
    wire [3:0] idx=MD_A[4:1];
    reg run=0,ack=0,sync=0;
    reg [7:0] pad=0;
    reg [10:0] cart=11'h0ff; // Japan, turbo, codemasters, 16 KiB page mask
    // Cooldown between complete TH transactions, ~3.05 ms at 42.97 MHz.
    reg [17:0] wait_pad=0;
    wire pad_ready=wait_pad==0;
    reg [3:0] write_idx;
    reg [15:0] write_data;
    always @(posedge pc)begin
        rst<={rst[1:0],console_reset || !locked};
        write_hist<={write_hist[1:0],regs && !MD_ASn && !MD_CELn && !MD_WELn};
        ack<=0;sync<=0;
        write_idx<=idx;
        write_data<=MD_D;
        if(!pad_ready)wait_pad<=wait_pad-1'b1;
        if(rst[2])begin run<=0;pad<=0;cart<=11'h0ff;wait_pad<=0;end
        else if(write_hist[2:1]==1)case(write_idx)
            2:run<=write_data[0];
            3:begin pad<=write_data[7:0]; wait_pad<=18'd131072; end
            4:if(!run)cart<=write_data[10:0];
            9:ack<=1;
            10:sync<=1;
            default:;
        endcase
    end
    // Clear work RAM before the game starts.
    reg [17:0] clear_count=0;
    wire cleared=clear_count[17];
    always @(posedge pc)
        if(rst[2]) clear_count<=0;
        else if(!cleared) clear_count<=clear_count+1'b1;
    wire live=run && cleared;
    wire clearing=!cleared && !rst[2];
    wire [15:0] left,right,pixels,frames,dropped,za;
    wire [7:0] zd;
    wire [21:0] rom_addr;
    wire [6:0] overlays;
    wire ram_wr,cart_sel,cart_wr,pix,tall,pal_wr,ready,bands,swaps;
    wire [14:0] cart_addr;
    wire [8:0] x,y;
    wire [4:0] index,pal_a;
    wire [11:0] pal_d;
    assign MD_DDIR=!MD_CELn && !MD_OEn;
    assign MD_DOEn=1'b0;
    reg [15:0] response;
    always @* case(idx)
        0:response=16'h4747;
        1:response=16'h000b;
        2:response={15'd0,run};
        3:response={8'd0,pad};
        4:response={5'd0,cart};
        5:response={15'd0,pad_ready};
        6:response={6'd0,swaps,bands,1'b0,overlays};
        7:response={15'd0,ready};
        8:response=frames;
        9:response=dropped;
        10:response=za;
        default:response=0;
    endcase
    assign MD_D=MD_DDIR?(regs?response:MD_A[21]?pixels:live?16'hffff:PSR0_D):16'hzzzz;
    // The game follows the 32 KiB launcher in PSRAM.
    wire [20:0] rom_word;
    wire rom_ce_n;
    wire [7:0] rom_q;
    gg_rom game(.clk(pc),.reset(!live),.a(rom_addr),.q(rom_q),.word(rom_word),.ce_n(rom_ce_n),.mem_q(PSR0_D));
    assign PSR0_A=live?{1'b0,rom_word}+22'h4000:{2'd0,MD_A[20:1]};
    assign PSR0_D=16'hzzzz;
    assign PSR0_OEn=live?rom_ce_n:MD_OEn;
    assign PSR0_CEn=live?rom_ce_n:MD_CELn || MD_A[21];
    assign PSR0_WEn=1'b1;assign PSR0_LBn=0;assign PSR0_UBn=0;
    // A CPU write is stable for at least 8 clocks (12 without turbo). Pulse WE inside it.
    reg [3:0] wphase=0;
    reg drive=0,we=0;
    always @(posedge pc) begin
        if(!live || !(ram_wr || cart_wr)) wphase<=0;
        else if(wphase!=15) wphase<=wphase+1'b1;
        drive<=live && (ram_wr || cart_wr) && wphase<9;
        we<=live && (ram_wr || cart_wr) && wphase>=2 && wphase<6;
    end
    reg zero_we=0;
    always @(posedge pc) zero_we<=clearing && clear_count[3:2]==1;
    assign SRM_A=clearing?{5'd0,clear_count[16:4]}:{5'd0,za[12:0]};
    assign SRM_D=clearing?16'd0:(drive && ram_wr)?{8'd0,zd}:16'hzzzz;
    assign SRM_CEn=!(live || clearing);
    assign SRM_OEn=!live || ram_wr;
    assign SRM_WEn=!(clearing?zero_we:we && ram_wr);
    assign SRM_LBn=!(live || clearing);assign SRM_UBn=1'b1;
    assign BRM_A={3'd0,cart_addr};
    assign BRM_D=(drive && cart_wr)?{8'hzz,zd}:16'hzzzz;
    assign BRM_OEn=!(live && cart_sel && !cart_wr);
    assign BRM_WEn=!(we && cart_wr);
    assign BRM_LBn=!(live && cart_sel);assign BRM_UBn=1'b1;
    wire stall;
    gg_sync lock(.clk(pc),.reset(rst[2]),.sync(sync),.tall(tall),.y(y),.stall(stall));
    gg_machine core(.clk(pc),.reset(!live),.codemasters(cart[8]),.turbo(cart[9]),.japan(cart[10]),.stall(stall),.page_mask(cart[7:0]),.pad(pad),
        .a(za),.dout(zd),.rom_addr(rom_addr),.rom_q(rom_q),
        .ram_wr(ram_wr),.ram_q(SRM_D[7:0]),.cart_sel(cart_sel),.cart_wr(cart_wr),
        .cart_addr(cart_addr),.cart_q(BRM_D[7:0]),.pix(pix),.x(x),.y(y),.tall(tall),.index(index),
        .pal_wr(pal_wr),.pal_a(pal_a),.pal_d(pal_d),.left(left),.right(right));
    gg_frame capture(.clk(pc),.reset(!live),.pix(pix),.x(x),.y(y),.tall(tall),.index(index),
        .pal_wr(pal_wr),.pal_a(pal_a),.pal_d(pal_d),.release_buf(ack),
        .address(MD_A[14:1]),.data(pixels),.overlays(overlays),.bands(bands),.swaps(swaps),.ready(ready),.frames(frames),.dropped(dropped));
    assign DAC_SCLK=1'b1;
    everboy_audio dac(.clk(pc),.enabled(live),.left(left),.right(right),
        .mclk(DAC_MCLK),.lrck(DAC_LRCK),.sdin(DAC_SDIN));
endmodule
