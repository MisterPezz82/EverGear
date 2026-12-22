// SPDX-License-Identifier: GPL-3.0-or-later
// Keeps the handheld in step with the console. The core clock runs about 331 ppm fast, and `stall` drops
// clocks to slow it down. The launcher writes `sync` as each console picture ends. By then the handheld should
// just have finished drawing: past line 168 (184 in tall mode), plus the time gg_frame needs to sort it.
// Before the game starts the timing waits on that line, so the first refresh is already in step.
module gg_sync(input clk,reset,sync,tall,input [8:0] y,output reg stall);
    wire [8:0] target=tall?9'd187:9'd171;
    // The line counter jumps ahead near the end of the frame. Undo that: 0-261.
    wire [8:0] pos=y>=9'd469 ? y-9'd250:y;
    wire [8:0] past=pos>=target ? pos-target:pos+9'd262-target;
    reg go;               // the launcher has started the clock
    reg [1:0] rate;       // 0 run fast, 1 slow down gently, 2 catch up from far away
    reg [9:0] count;
    always @(posedge clk)
        if(reset) begin go<=0;rate<=0;count<=0;stall<=0; end
        else begin
            count<=count+1'b1;
            if(sync) begin
                go<=1;
                rate<=past>=9'd200 ? 2'd0:past>=9'd4 ? 2'd2:2'd1;
            end
            stall<=go?(rate==1 && count==0) || (rate==2 && count[6:0]==0):!sync && pos==target;
        end
endmodule
