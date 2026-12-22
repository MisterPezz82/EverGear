// SPDX-License-Identifier: GPL-3.0-or-later
// Sega and Codemasters banking. ROM offsets are in bytes from the cartridge start.
module gg_mapper(input clk,reset,codemasters,input [7:0] page_mask,
    input [15:0] a,input [7:0] d,input wr,
    output [21:0] rom_addr,output cart_ram,output [14:0] cart_addr);
    reg [7:0] b0,b1,b2,ctrl;
    reg code_ram;
    always @(posedge clk)
        if(reset) begin b0<=0;b1<=1;b2<=codemasters?8'd0:8'd2;ctrl<=0;code_ram<=0; end
        else if(wr) begin
            if(codemasters) case(a)
                16'h0000:b0<=d;
                16'h4000:begin b1<={1'b0,d[6:0]};code_ram<=d[7];end
                16'h8000:b2<=d;
                default:;
            endcase
            else case(a)
                16'hfffc:ctrl<=d;
                16'hfffd:b0<=d;
                16'hfffe:b1<=d;
                16'hffff:b2<=d;
                default:;
            endcase
        end
    wire fixed=!codemasters && a[15:10]==0;
    wire [7:0] bank=fixed?8'd0:a[15:14]==0?b0:a[15:14]==1?b1:b2;
    assign rom_addr={bank&page_mask,a[13:0]};
    assign cart_ram=codemasters?(code_ram && a[15:13]==3'b101):(ctrl[3] && a[15:14]==2'b10);
    assign cart_addr=codemasters?{2'b00,a[12:0]}:{ctrl[2],a[13:0]};
endmodule
