// SPDX-License-Identifier: GPL-3.0-or-later
// Game reads from pseudo-static RAM. The chip can only refresh itself while it is deselected, so
// each new address gets one short select pulse and the word is kept here. Holding the chip
// selected for a whole game (0.1 to 0.5) let its contents decay.
// Six clocks are 140 ns. The CPU holds each address for at least two of its cycles (16 clocks in turbo), so
// deselected clocks follow every read, and data is ready before the CPU can sample it.
module gg_rom(input clk,reset,input [21:0] a,output [7:0] q,
    output reg [20:0] word,output reg ce_n,input [15:0] mem_q);
    reg [2:0] n;
    reg valid;
    reg [15:0] kept;
    assign q=a[0]?kept[7:0]:kept[15:8];
    always @(posedge clk)
        if(reset) begin ce_n<=1;n<=0;valid<=0; end
        else if(!ce_n) begin
            n<=n+1'b1;
            if(n==5) begin ce_n<=1;kept<=mem_q; end
        end
        else if(!valid || word!=a[21:1]) begin word<=a[21:1];valid<=1;ce_n<=0;n<=0; end
endmodule
