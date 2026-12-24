// SPDX-License-Identifier: GPL-3.0-or-later
// Two 160x144 pages of 5-bit palette indices, stored tile by tile, four pixels
// to a word. The host copies one complete ready-made picture each refresh:
//   0000-167f  360 base tiles          1680-197f  up to 48 overlay tiles
//   1c00-1e33  plane words, 32 a row   1f00-1f1f  palette   2000-20bf  sprites
//   1f21-1f2f  backdrop colours        2400-251f  18 backdrop tiles, one for each row of the picture
// Entries 1-15 use palette line 0 and 17-31 line 1. A tile holding both keeps its
// line 0 pixels in the base and puts the rest in a sprite, unless line 0 has the very same
// colours. After 48 of those, line 1 pixels borrow the nearest line 0 colour. Neighbours share
// sprites up to 32 wide, as the console draws only 16 a line. Entry 0 is the backdrop, and also
// a candidate stand-in: a clear pixel shows it.
// Some games change an entry line by line as the picture is drawn, for a sky or a road. One such entry a picture
// is followed: its pixels are left clear, and the backdrop behind them has the entry's colour of each line, from up
// to 15 colours. If it isn't entry 0, it and entry 0 trade places. That is only done while such changes
// go on, and the 18 backdrop tiles are then sent instead of 18 of the overlays.
// Other games swap several entries at once, up to twice a picture, each swap spread over a few lines. That makes three
// zones. The first and third share palette line 0 and the second has line 2, which is sent as the backdrop colours are.
// Pixels keep the game's entry numbers here. Every colour used gets a place in its line, and the place is looked up as the host reads,
// from the line and the entry. Where 16-31 are swapped too, the second zone's go in line 2 as well. Entries that aren't swapped get a place in both lines, so they never split a tile.
module gg_frame(input clk,reset,pix,input [8:0] x,y,input tall,input [4:0] index,
    input pal_wr,input [4:0] pal_a,input [11:0] pal_d,
    input release_buf,input [13:0] address,output reg [15:0] data,output [6:0] overlays,output bands,output swaps,
    output reg ready,output reg [15:0] frames,dropped);
    localparam LIMIT=7'd48,LIMIT_BANDS=7'd30;
    (* ramstyle="M9K,no_rw_check" *) reg [19:0] mem[0:11519];
    (* ramstyle="M9K,no_rw_check" *) reg [17:0] info[0:511];  // line 1 entries used, has line 0
    (* ramstyle="M9K,no_rw_check" *) reg [3:0] modes[0:1023]; // 0 line 0, 1 line 1, 2 both, 3 merged
    (* ramstyle="M9K,no_rw_check" *) reg [12:0] slots[0:255]; // sprite width-1, tile row, column
    (* ramstyle="M9K,no_rw_check" *) reg [8:0] shadow[0:31];
    (* ramstyle="M9K,no_rw_check" *) reg [8:0] pal[0:511]; // a page: 0-143 lines, 192 palette, 224 backdrop
    reg [3:0] near[0:31];      // {page, entry-16}: stand-in from entries 1-15
    reg [3:0] zero[0:1];       // stand-in for entry 16 from 17-31
    reg [6:0] count[0:1];
    // Palette writes pass through the colour table, two clocks behind.
    wire [8:0] matched; reg wr1,wr2,wr3; reg [4:0] wa1,wa2; reg [11:0] wd1;
    gg_match table_i(.clk(clk),.a(wd1),.q(matched));
    always @(posedge clk) begin
        wr1<=pal_wr;wa1<=pal_a;wd1<=pal_d; wr2<=wr1;wa2<=wa1;wr3<=wr2;
        if(wr2) shadow[wa2]<=matched;
    end

    // Capture.
    reg back;
    wire [8:0] top=tall?9'd40:9'd24;
    wire [7:0] px=x[7:0]-8'd49;
    wire [7:0] py=y[7:0]-top[7:0];
    wire in_view=x>=49 && x<=208 && y>=top && y<top+144;
    reg [8:0] row; // 20 * (py/8)
    always @(posedge clk) row<={py[7:3],4'd0}+{2'd0,py[7:3],2'd0};
    wire [8:0] tile=row+px[7:3];
    reg active,first,last;
    reg [14:0] shift; reg [19:0] word; reg [2:0] step;
    reg [13:0] wa; reg [8:0] ia; reg [17:0] was,info_d; reg mem_we,info_we;
    // The entry followed in this picture, and whether entry 16 always has entry 0's colour.
    reg bon,pair; reg [3:0] be; wire swap=bon && be!=0;
    function automatic [16:0] kind(input [4:0] v);
        kind={v[4] && !(pair && v[3:0]==0)?16'd1<<v[3:0]:16'd0,!v[4] && (v[3:0]!=0 || swap) && !(bon && v[3:0]==be)};
    endfunction
    wire [16:0] kinds=kind(word[4:0])|kind(word[9:5])|kind(word[14:10])|kind(word[19:15]);
    always @(posedge clk) if(mem_we) mem[wa]<=word;

    // End of frame. 0: copy palette. 1: nearest colours. 2: sort the tiles.
    reg walking; reg [1:0] phase; reg [5:0] walk; reg [4:0] target_i;
    reg [4:0] sa,sa1; reg [8:0] sq,target; reg [4:0] best_err; reg [3:0] best;
    function automatic [2:0] gap(input [2:0] a,input [2:0] b); gap=a>b?a-b:b-a; endfunction
    function automatic [4:0] far(input [8:0] a,input [8:0] b); far=gap(a[8:6],b[8:6])+gap(a[5:3],b[5:3])+gap(a[2:0],b[2:0]); endfunction
    reg [8:0] c0,c16,ce; // entries 0, 16 and the followed one, as they are now
    wire [8:0] sqx=sw && sa1[4] && ever[sa1]?v0[sa1]:swap && sa1=={1'b0,be}?c0:sq;
    wire [4:0] err=far(sqx,target);
    reg pal_we; reg [4:0] pal_i;
    // The colours down the picture: each line's place among up to 15, looked up once a line.
    reg scan,line_we,col_we; reg [4:0] si; reg [3:0] used,place; reg [4:0] place_err; reg [8:0] sc; reg [7:0] sl; reg [8:0] cols[0:15];
    wire [4:0] cerr=far(cols[si[3:0]],sc);
    wire [7:0] pal_wa=line_we?sl:col_we?{sw && !grp?4'hc:4'he,place}:{3'b110,pal_i};
    wire [8:0] pal_wd=line_we?{5'd0,place}:col_we?sc:sqx;
    reg any,any0,was_any,same; reg [3:0] vote,vote_n; reg [4:0] hold;
    reg [3:0] be_pg[0:1]; reg [1:0] bon_pg,pair_pg;
    wire changing=y>=top && y<top+143;
    // Swaps: where each one starts, and how many lines later each entry follows. 7 also stands for one that is still awaited.
    reg sw,more; reg [1:0] kc; reg [31:0] pm1,pm2,ch1,ch2; reg [1:0] sw_pg;
    reg [7:0] b1[0:1],b2[0:1]; reg [2:0] o1[0:63],o2[0:63]; reg [31:0] mv[0:1];
    (* ramstyle="logic" *) reg [8:0] v0[0:31],v1[0:31],v2[0:31];
    (* ramstyle="logic" *) reg [3:0] sm[0:127],ss[0:31]; // ss: 16-31 in the second zone
    // {page, zone, entry}: the entry's place in its palette line
    (* ramstyle="logic" *) reg [3:0] near1[0:31]; reg [15:0] exact1;
    reg [47:0] uz; reg [15:0] un,us,ut; // entries seen in each zone, seen without being swapped, 16-31 seen, and 16-31 seen in the second zone
    wire [7:0] from=py+(x>=49 && x<488); // y goes up at 487, and then x runs from 488 to 511 before 0
    wire [7:0] since=from-(kc==1?b1[back]:b2[back]);
    wire [31:0] ever=ch1|ch2;
    function automatic follows(input [7:0] l,input [7:0] b,input [2:0] o); reg [7:0] d; begin d=l-b; follows=l>=b && (d[7:3]!=0 || d[2:0]>=o); end endfunction
    reg [7:0] pl; reg [17:0] kk; reg kn; reg [19:0] ncol; reg [4:0] col; reg final_row; reg [16:0] kall;
    reg [6:0] gneed; // tiles that need an overlay because a swap crosses them: these come first
    wire [4:0] pe=word[19:15]; // the pixel being sorted; the word turns round
    wire pa1=follows(pl,b1[back],o1[{back,pe}]),pa2=follows(pl,b2[back],o2[{back,pe}]);
    wire pmv=pm1[pe]|pm2[pe]|ever[pe];
    wire odd=pl>=b1[back] && pl<b2[back];
    wire [17:0] ks=(first?18'd0:was)|kk; wire kn_all=kn || (!first && ncol[col]);
    // Giving colours their places
    reg grp,only; reg [1:0] part; reg [2:0] as; reg [3:0] ae;
    wire [1:0] az=part==0?{1'b0,grp}:2'd2;
    reg tail; // the second zone's 16-31
    wire [4:0] ax={only || tail,ae};
    wire amv=mv[back][ax];
    wire [8:0] a0=ever[ax]?v0[ax]:sq; wire [8:0] a1c=ch1[ax]?v1[ax]:a0;
    reg twice,any_s; wire many=(ever&(ever-1'b1))!=0 && ever!=32'h10001 || ever[15:0]==0 && ever[31:16]!=0;
    wire swapped=many && !more && !twice;
    integer q;
    always @(posedge clk) sq<=shadow[sa];
    always @(posedge clk) if(pal_we || line_we || col_we) pal[{back,pal_wa}]<=pal_wd;
    reg [8:0] ti; reg [4:0] tx,ty; reg [1:0] ts;
    wire [8:0] info_a=walking?ti:ia;
    always @(posedge clk) begin if(info_we) info[ia]<=info_d; was<=info[info_a]; end
    reg mode_we,slot_we; reg [3:0] mode_d;
    always @(posedge clk) if(mode_we) modes[{back,ti}]<=mode_d;
    reg [6:0] n,slot_n,head; reg [1:0] wide; reg [12:0] slot_d,head_d; reg join_ok,join_g,grow;
    reg [15:0] exact; // line 1 entries with an identical stand-in
    wire both=was[0] && was[16:1]!=0;
    wire g0=was[0],g1=was[17],s_any=was[16:1]!=0;
    wire over_g=g0 && g1 && n<LIMIT;
    wire over_s=(g0 || g1) && !(g0 && g1) && (was[16:1]&~(g0?exact:exact1))!=0 && n+gneed<LIMIT;
    wire over=sw?over_g || over_s:both && (was[16:1]&~exact)!=0 && n<(bon?LIMIT_BANDS:LIMIT);
    always @(posedge clk) if(slot_we) slots[{back,slot_n}]<=slot_d;
    reg pend; // a finished page is waiting for the host to let go of the other
    always @(posedge clk) begin
        mem_we<=0; info_we<=0; mode_we<=0; slot_we<=0; pal_we<=0; line_we<=0; col_we<=0;
        if(reset) begin
            back<=0;active<=0;step<=0;walking<=0;ready<=0;pend<=0;frames<=0;dropped<=0;last<=0;
            count[0]<=0;count[1]<=0;
            bon<=0;pair<=0;be<=0;hold<=0;was_any<=0;any<=0;any0<=0;vote_n<=0;scan<=0;used<=0;same<=1;bon_pg<=0;pair_pg<=0;
            sw<=0;more<=0;kc<=0;pm1<=0;pm2<=0;ch1<=0;ch2<=0;sw_pg<=0;twice<=0;any_s<=0;tail<=0;b1[0]<=255;b1[1]<=255;b2[0]<=255;b2[1]<=255;grp<=0;only<=0;
        end else begin
            if(release_buf) begin
                ready<=pend; pend<=0;
                if(pend) begin back<=!back;frames<=frames+1'b1; end
            end
            if(pix && in_view && !walking) begin
                if(px==0 && py==0) begin
                    active<=1; used<=0; uz<=0; un<=0; us<=0; ut<=0; gneed<=0; b1[back]<=255; b2[back]<=255;
                    if(pend && !release_buf) begin pend<=0;dropped<=dropped+1'b1; end
                end
                shift<={shift[9:0],index};
                if(px[1:0]==3 && active) begin
                    word<={shift,index};
                    wa<=(back?14'd5760:14'd0)+{1'b0,tile,py[2:0],px[2]};
                    ia<=tile; pl<=py; col<=px[7:3]; kk<=0; kn<=0; final_row<=py[2:0]==7 && px[2];
                    first<=py[2:0]==0 && !px[2];
                    last<=px==159 && py==143;
                    step<=1;
                end
            end
            // Follow the palette. sq still holds the entry's old colour when the new one is written.
            if(!walking) begin
                sa<=pal_wr?pal_a:{1'b0,be};
                if(sa1=={1'b0,be} && !wr2 && !wr3) ce<=sq; // not while it's being written
            end
            if(wr2) begin
                if(wa2==0) c0<=matched;
                if(wa2==16) c16<=matched;
                if(wa2=={1'b0,be}) ce<=matched;
                if(!wr3 && !walking && changing && from!=0 && sq!=matched) begin
                    if(wa2[4]) any_s<=1;
                    if(!ever[wa2]) v0[wa2]<=sq;
                    if(!wa2[4] && un[wa2[3:0]]) begin uz[{2'd0,wa2[3:0]}]<=1; if(kc!=0) uz[{2'd1,wa2[3:0]}]<=1; end // not foreseen
                    if(kc==0 || (kc==1 && since>=8)) begin
                        kc<=kc+1'b1;
                        if(kc==0) begin
                            b1[back]<=from;v1[wa2]<=matched;ch1[wa2]<=1;
                            for(q=0;q<32;q=q+1) o1[{back,q[4:0]}]<=pm1[q] && q[4:0]!=wa2?3'd7:3'd0;
                        end else begin
                            b2[back]<=from;v2[wa2]<=matched;ch2[wa2]<=1;
                            for(q=0;q<32;q=q+1) o2[{back,q[4:0]}]<=pm2[q] && q[4:0]!=wa2?3'd7:3'd0;
                        end
                    end else if(since<8) begin
                        if(kc==1 ? ch1[wa2]:ch2[wa2]) twice<=1;
                        if(kc==1) begin v1[wa2]<=matched;ch1[wa2]<=1;o1[{back,wa2}]<=since[2:0]; end
                        else begin v2[wa2]<=matched;ch2[wa2]<=1;o2[{back,wa2}]<=since[2:0]; end
                    end else more<=1;
                end
                if(!wr3 && !wa2[4] && !walking && changing && sq!=matched) begin
                    any<=1;
                    if(wa2==0) any0<=1;
                    else if(vote_n==0) begin vote<=wa2[3:0];vote_n<=1; end
                    else if(vote==wa2[3:0]) vote_n<=vote_n+(vote_n!=15);
                    else vote_n<=vote_n-1'b1;
                end
            end
            if(pix && in_view && !walking && !sw && px==80) begin
                scan<=1;si<=1;place_err<=31;place<=0;sl<=py;sc<=be==0?c0:ce;
                if(c0!=c16) same<=0;
            end
            if(scan) begin
                if(si<={1'b0,used}) begin
                    if(cerr<place_err) begin place_err<=cerr;place<=si[3:0]; end
                    si<=si+1'b1;
                end else if(place_err!=0 && used!=15) begin
                    used<=used+1'b1;place<=used+1'b1;cols[used+4'd1]<=sc;col_we<=1;place_err<=0;
                end else begin line_we<=1;scan<=0; end
            end
            if(step!=0) step<=step+1'b1;
            if(step==1) kall<=kinds;
            if(step>=1 && step<=4) begin
                word<={word[14:0],word[19:15]}; // back as it was after four
                if(pe[4] && pmv && pa1 && !pa2) begin kk[17]<=1;ut[pe[3:0]]<=1; end
                else if(pe[4]) begin kk[5'd1+pe[3:0]]<=1;us[pe[3:0]]<=1; end
                else if(!pmv) begin kn<=1;un[pe[3:0]]<=1; end
                else begin
                    if(pa1 && !pa2) kk[17]<=1; else kk[0]<=1;
                    uz[{pa2?2'd2:pa1?2'd1:2'd0,pe[3:0]}]<=1;
                end
            end
            if(step==6) begin
                mem_we<=1; info_we<=1; ncol[col]<=kn_all; if(final_row && ks[0] && ks[17]) gneed<=gneed+1'b1;
                info_d<=!sw?(first?18'd0:was)|{1'b0,kall}:final_row && kn_all && !ks[0] && !ks[17]?ks|(odd?18'h20000:18'h1):ks;
            end
            if(step==7 && last) begin walking<=1;phase<=0;walk<=0;active<=0;last<=0; end
            sa1<=sa;
            if(walking) case(phase)
            0:begin
                walk<=walk+1'b1; sa<=walk[4:0];
                pal_we<=walk>=1 && walk<=32; pal_i<=walk[4:0]-1'b1;
                if(walk==34) begin
                    phase<=sw?2'd3:2'd1;walk<=0;target_i<=sw?5'd16:5'd0;
                    grp<=0;part<=0;ae<=0;as<=0;used<=0;only<=0;mv[back]<=pm1|pm2|ever;
                end
            end
            // Swap pictures only. For each palette line: places for the swapped entries of its zones, then for the others,
            // and then a stand-in for each of 16-31 that was seen, or a place if one is free.
            3:begin
                if(as==0) begin
                    sa<=ax;
                    if(tail?ut[ae] && amv:only?us[ae]:(part==3?!amv && un[ae]:amv && uz[{az,ae}])) as<=1;
                    else begin
                        ae<=ae+1'b1;
                        if(ae==15) begin
                            if(only) begin only<=0;part<=0;grp<=1;used<=0; if(grp) begin phase<=1;walk<=0; end end
                            else if(tail) begin tail<=0;only<=1; end
                            else if(part==3) begin if(grp) tail<=1; else only<=1; end else part<=part==0 && !grp?2'd1:2'd3;
                        end
                    end
                end else if(as<3) as<=as+1'b1;
                else if(as==3) begin
                    sc<=only?a0:tail?a1c:part==3?sq:part==1?(ch2[ax]?v2[ax]:a1c):grp?a1c:a0;
                    scan<=1;si<=1;place<=0;place_err<=31; as<=4;
                end else if(as==4) as<=5;
                else if(!scan) begin
                    as<=0; ae<=ae+1'b1;
                    if(tail) ss[{back,ae}]<=place; else if(!only) sm[{back,part==3?{1'b0,grp}:az,ae}]<=place;
                    else if(!grp) begin near[{back,ae}]<=place;exact[ae]<=place_err==0; end
                    else begin near1[{back,ae}]<=place;exact1[ae]<=place_err==0; end
                    if(ae==15) begin
                        if(tail) begin tail<=0;only<=1; end
                        else if(!only) begin if(part==3) begin if(grp) tail<=1; else only<=1; end else part<=part==0 && !grp?2'd1:2'd3; end
                        else begin only<=0;part<=0;grp<=1;used<=0; if(grp) begin phase<=1;walk<=0; end end
                    end
                end
            end
            // target_i 0-15 finds a stand-in among 1-15 for 16-31, then 16 one for entry 16.
            1:begin
                walk<=walk+1'b1;
                sa<=walk==16?5'd0:walk==0?(target_i[4]?5'd16:{1'b1,target_i[3:0]}):{target_i[4],walk[3:0]};
                if(walk==2) begin target<=sq;best_err<=5'd31; end
                if(walk>=3 && walk<19 && err<best_err && !(bon && sa1[3:0]==0)) begin best<=sa1[3:0];best_err<=err; end
                if(walk==19) begin
                    if(target_i[4]) zero[back]<=best; else begin near[{back,target_i[3:0]}]<=best;exact[target_i[3:0]]<=best_err==0; end
                    walk<=0; target_i<=target_i+1'b1;
                    if(target_i[4]) begin phase<=2;ti<=0;tx<=0;ty<=0;ts<=0;n<=0;join_ok<=0;grow<=0; end
                end
            end
            2:begin
                ts<=ts+1'b1;
                if(ts==2) begin
                    mode_we<=1; mode_d<=sw?{over_g,over_s,!g0 && g1,!g0 && !g1}:!both?{3'b0,was[16:1]!=0}:over?4'd2:4'd3;
                    slot_n<=n; slot_d<={sw && over_g,2'd0,ty,tx}; grow<=0; join_ok<=over && tx!=19; join_g<=over_g;
                    if(over_g && sw) gneed<=gneed-1'b1;
                    if(over) begin
                        slot_we<=1;n<=n+1'b1;
                        if(join_ok && wide!=3 && (!sw || join_g==over_g)) begin grow<=1;wide<=wide+1'b1; end
                        else begin head<=n;wide<=0;head_d<={sw && over_g,2'd0,ty,tx}; end
                    end
                end
                if(ts==3) begin
                    if(grow) begin slot_we<=1;slot_n<=head;slot_d<={head_d[12],wide,head_d[9:0]}; end
                    ti<=ti+1'b1; tx<=tx==19?5'd0:tx+1'b1; if(tx==19) ty<=ty+1'b1;
                    if(ti==359) begin
                        walking<=0; count[back]<=n;
                        be_pg[back]<=be;bon_pg[back]<=bon;pair_pg[back]<=pair;sw_pg[back]<=sw;
                        // What to follow in the next picture. A single change starts nothing, and once the changes stop the
                        // backdrop goes back to one colour, entry 0, for 16 pictures before it is left alone.
                        if((any || any_s && swapped) && (was_any || hold!=0)) begin hold<=31;bon<=1;be<=any0?4'd0:vote; pair<=any0 && same;
                            // Two entries or more, in one or two swaps
                            sw<=swapped; if(swapped) begin be<=0;pair<=0; end
                        end
                        else if(hold!=0) begin hold<=hold-1'b1; if(hold<=16) begin be<=0;pair<=0;sw<=0; end end
                        if(hold==1 && !any && !(any_s && swapped)) bon<=0;
                        was_any<=any || any_s && swapped;any<=0;any_s<=0;twice<=0;any0<=0;vote_n<=0;same<=1;
                        // An entry can miss a turn when both its colours are the same, so it is still expected while the swaps go on.
                        pm1<=ch1|(sw && swapped?pm1:32'd0);pm2<=ch2|(sw && swapped?pm2:32'd0);ch1<=0;ch2<=0;kc<=0;more<=0;grp<=0;
                        if(!ready || release_buf) begin ready<=1;back<=!back;frames<=frames+1'b1; end
                        else pend<=1;
                    end
                end
            end
            endcase
        end
    end

    // Host side: data settles five clocks (116 ns) after the address.
    wire show=!back;
    assign overlays=count[show]; assign bands=bon_pg[show] && !sw_pg[show]; assign swaps=sw_pg[show];
    reg hs,hp; reg [3:0] he; always @(posedge clk) begin he<=be_pg[show];hs<=bon_pg[show] && be_pg[show]!=0;hp<=pair_pg[show]; end
    reg [13:0] a1,a2,a3; reg [12:0] s1,s2,s3; reg [12:0] m1; reg [19:0] w3,w4; reg [3:0] k3;
    reg [8:0] p3; reg [8:0] t3; reg over3,over4,merge4; reg [15:0] other4; reg pat4;
    wire [12:0] in=address[12:0]-13'd5760;
    wire [6:0] slot=address[13]?address[8:2]:in[10:4];
    always @(posedge clk) begin a1<=address; s1<=slots[{show,slot}]; end
    wire [8:0] s_tile={s1[9:5],4'd0}+{2'd0,s1[9:5],2'd0}+s1[4:0];
    wire over1=!a1[13] && a1[12:0]>=5760;
    wire map1=!a1[13] && a1[12:10]==7;
    wire [8:0] c_tile={a1[9:5],4'd0}+{2'd0,a1[9:5],2'd0}+a1[4:0];
    always @(posedge clk) begin a2<=a1; s2<=s1; m1<=map1?{c_tile,4'd0}:over1?{s_tile,a1[3:0]}:a1[12:0]; end
    reg over2; always @(posedge clk) over2<=over1;
    always @(posedge clk) w3<=mem[(show?14'd5760:14'd0)+{1'b0,m1}];
    always @(posedge clk) k3<=modes[{show,m1[12:4]}];
    always @(posedge clk) p3<=pal[{show,a2[13]?a2[8:1]:{2'b11,a2[5:0]}}];
    always @(posedge clk) begin a3<=a2; s3<=s2; t3<=m1[12:4]; over3<=over2; end
    wire [6:0] sn=a3[8:2]; wire live=sn<count[show];
    wire [6:0] follow=sn+7'd1+s3[11:10];
    always @(posedge clk) begin
        w4<=w3; over4<=over3; merge4<=k3==3; pat4<=!a3[13] && a3[12:0]<7168;
        line1<=k3==1;
        if(a3[13] && a3[10]) other4<={4{p3[3:0]}};
        else if(a3[13]) case(a3[1:0])
            0:other4<=live?16'd164+{s3[9:5],3'd0}:16'd0;
            1:other4<={4'd0,s3[11:10],3'd0,follow<count[show]?follow:7'd0};
            2:other4<=(s3[12]?16'h4000:16'h2000)+16'd360+sn;
            3:other4<=16'd176+{s3[4:0],3'd0};
        endcase
        else if(a3[9:8]==3) other4<={4'd0,p3[8:6],1'b0,p3[5:3],1'b0,p3[2:0],1'b0};
        else other4<=swaps3?{1'b0,k3[1],k3[0],4'd0,t3}:{2'd0,k3==1,4'd0,t3};
    end
    reg line1;
    // Swap pictures: each pixel's zone from its line, then its place.
    reg swaps3; reg [7:0] y3; reg [3:0] k4; reg kind4; reg [7:0] z4; reg [3:0] m4;
    wire [17:0] row2=m1[12:4]*9'd205;
    always @(posedge clk) begin swaps3<=swaps; y3<={row2[16:12],m1[3:1]}; k4<=k3; kind4<=s3[12]; end
    genvar g;
    generate for(g=0;g<4;g=g+1) begin:zones
        wire [4:0] f=w3[g*5+:5]; wire z1=follows(y3,b1[show],o1[{show,f}]),z2=follows(y3,b2[show],o2[{show,f}]);
        always @(posedge clk) begin z4[g*2+:2]<=z2?2'd2:z1?2'd1:2'd0; m4[g]<=mv[show][f]; end
    end endgenerate
    function automatic [3:0] place_of(input [4:0] v,input [1:0] z,input m);
        if(over4 && kind4) place_of=m && z==1?(v[4]?ss[{show,v[3:0]}]:sm[{show,2'd1,v[3:0]}]):4'd0;
        else if(v[4] && m && z==1) place_of=over4 || k4[0] || k4[3]?4'd0:ss[{show,v[3:0]}];
        else if(over4 || k4[0]) place_of=v[4]?(v[3:0]==0?zero[show]:v[3:0]):4'd0;
        else if(v[4]) place_of=k4[2]?4'd0:k4[1]?near1[{show,v[3:0]}]:near[{show,v[3:0]}];
        else if(m && k4[3] && z==1) place_of=0;
        else place_of=sm[{show,m?z:{1'b0,k4[1]},v[3:0]}];
    endfunction
    function automatic [3:0] dot(input [4:0] v);
        if(hp && v==16) dot=0;
        else if(over4 || line1) dot=v[4]?(v[3:0]==0?zero[show]:v[3:0]):4'd0;
        else dot=!v[4]?(!hs?v[3:0]:v[3:0]==he?4'd0:v[3:0]==0?he:v[3:0]):merge4?near[{show,v[3:0]}]:4'd0;
    endfunction
    always @(posedge clk) data<=pat4 && swaps3?{place_of(w4[19:15],z4[7:6],m4[3]),place_of(w4[14:10],z4[5:4],m4[2]),place_of(w4[9:5],z4[3:2],m4[1]),place_of(w4[4:0],z4[1:0],m4[0])}:pat4?{dot(w4[19:15]),dot(w4[14:10]),dot(w4[9:5]),dot(w4[4:0])}:other4;
endmodule
