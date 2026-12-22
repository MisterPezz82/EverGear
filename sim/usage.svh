  // What a game changes in the handheld's video chip each frame, for sizing a direct translation.
  reg [511:0] dirty=0; reg [255:0] mapd[0:3]; reg [13:0] va=0; reg [1:0] vc=0; reg latch=0,ow=1,orr=1; reg [7:0] lo=0; reg [8:0] oy=0;
  reg [3:0] r2=15; reg [6:0] r5=127; integer maps=0,sprs=0,cols=0,midv=0,midr=0,midc=0,fr=0,k,nd,uf; initial uf=$fopen("/dev/null","w");
  // Shadow of video memory from the bus alone, and per-frame sprite table dumps (+sat=file).
  reg [7:0] sv[0:16383]; reg [7:0] rg[0:15]; reg [8:0] s0=0,s1=0; integer sf=0,j; string sn;
  initial if($value$plusargs("sat=%s",sn)) sf=$fopen(sn,"w");
  always @(posedge clk) if(ow && !core.vdp_wr_n) begin
    if(!a[0] && vc!=3) sv[va]<=d;
    if(a[0] && latch && d[7:6]==2) rg[d[3:0]]<=lo;
  end
  always @(posedge clk) if(sf!=0 && oy!=24 && y==24) begin
    $fwrite(sf,"%0d %0d %0d %02x %02x %02x %0d ",fr,s0,s1,rg[1],rg[5],rg[6],sprs);
    for(j=0;j<64;j=j+1) $fwrite(sf,"%02x",sv[{rg[5][6:1],2'b00,j[5:0]}]);
    $fwrite(sf," "); for(j=0;j<128;j=j+1) $fwrite(sf,"%02x",sv[{rg[5][6:1],1'b1,j[6:0]}]);
    $fwrite(sf,"\n");
  end
  initial begin string un; if($value$plusargs("usage=%s",un)) uf=$fopen(un,"w"); end
  wire act=y>=24 && y<168;
  always @(posedge clk) begin
    ow<=core.vdp_wr_n; orr<=core.vdp_rd_n; oy<=y;
    if(orr && !core.vdp_rd_n) begin latch<=0; if(!a[0]) va<=va+1'b1; end
    if(ow && !core.vdp_wr_n) begin
      if(a[0]) begin
        latch<=!latch;
        if(!latch) begin lo<=d; va[7:0]<=d; end
        else begin va<={d[5:0],lo}; vc<=d[7:6]; if(d[7:6]==0) va<={d[5:0],lo}+1'b1;
          if(d[7:6]==2) begin if(act) midr<=midr+1; if(d[3:0]==2) r2<=lo[3:0]; if(d[3:0]==5) r5<=lo[6:0]; end end
      end else begin
        latch<=0; va<=va+1'b1;
        if(vc==3) begin cols<=cols+1; if(act) midc<=midc+1; end
        else if(va[13:11]==r2[3:1] && va[10:8]!=7) maps<=maps+1;
        else if(va[13:8]==r5[6:1]) begin sprs<=sprs+1; if(sprs==0) s0<=y; s1<=y; end
        else begin dirty[va[13:5]]<=1; if(act) midv<=midv+1; end
      end
    end
    if(oy!=168 && y==168) begin
      nd=0; for(k=0;k<512;k=k+1) nd=nd+{31'd0,dirty[k]}; fr<=fr+1;
      $fdisplay(uf,"%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d",fr,nd,maps,sprs,cols,midv,midr,midc);
      dirty<=0;maps<=0;sprs<=0;cols<=0;midv<=0;midr<=0;midc<=0;
    end
  end
  final $fclose(uf);
endmodule
