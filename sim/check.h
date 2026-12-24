#include <cstdio>
#include <vector>
#include <cstdlib>
struct Check{long exact=0,near=0,bad=0,off=0;int most=0;
 static int gap(int a,int b){int e=0;for(int s=1;s<12;s+=4)e+=abs((a>>s&7)-(b>>s&7));return e;}
 // The colour of every pixel as the console shows it. truth has the right colour of each, or -1 where a line changed partway along.
 long faded=0,fexact=0,fnear=0;
 template<class F> void run_bands(F rd,const std::vector<int>&f,const std::vector<int>&truth,int count,FILE*dump){
  int cols[16]; for(int i=1;i<16;i++)cols[i]=rd(0x1f20+i); std::vector<int> s(288); for(int i=0;i<288;i++)s[i]=rd(0x2400+i);
  std::vector<int> scr; int pal[48]; long b0=bad,e0=exact,n0=near,o0=off; index_check=false; run(rd,f,count,nullptr,nullptr,&scr,pal); index_check=true;
  exact=e0;near=n0;off=o0; faded++; if(count>30)bad++;
  for(int i=0;i<23040;i++){int y=i/160,x=i%160,b=s[y*2+(x%8)/4]>>(12-4*(x%4))&15; if(!b){bad++;continue;}
   int got=scr[i]?pal[scr[i]]:cols[b]; if(truth[i]<0)continue;
   if(got==truth[i]){fexact++;continue;}
   int d=99; for(int k=1;k<16;k++)d=std::min(d,gap(pal[k],truth[i])); int d1=99; for(int k=1;k<16;k++)d1=std::min(d1,gap(pal[16+k],truth[i]));
   int g=gap(got,truth[i]); if(f[i]<16||(g!=d&&g!=d1))bad++; else fnear++;}
  (void)b0; }
 // A picture in which the game swaps colours: every pixel must be opaque and right, or for entries 16-31 the nearest there is.
 long swapped=0,sexact=0,snear=0;
 template<class F> void run_swaps(F rd,const std::vector<int>&f,const std::vector<int>&truth,int count,bool strict=true){
  std::vector<int> scr; int pal[48]; long e0=exact,n0=near,o0=off; index_check=false; run(rd,f,count,nullptr,nullptr,&scr,pal); index_check=true;
  exact=e0;near=n0;off=o0;swapped++; bool on[48]={0}; for(int v:scr)on[v]=true;
  for(int i=0;i<23040;i++){ if(truth[i]<0)continue; if(scr[i]&&pal[scr[i]]==truth[i]){sexact++;continue;}
   int g=scr[i]?gap(pal[scr[i]],truth[i]):99,d=99,d1=99,d2=99; for(int k=17;k<32;k++)d1=std::min(d1,gap(pal[k],truth[i])); for(int k=1;k<16;k++){if(on[k])d=std::min(d,gap(pal[k],truth[i]));if(on[32+k])d2=std::min(d2,gap(pal[32+k],truth[i]));}
   if(!scr[i]||(strict&&f[i]<16)||(g!=d&&g!=d2&&g>std::max(d,d2)&&!(f[i]==16&&g==d1))){bad++; if(getenv("SHOW")&&bad%40==1)printf("  px %d,%d entry %d want %03x got %03x (place %d) d %d %d g %d\n",i%160,i/160,f[i],truth[i],scr[i]?pal[scr[i]]:0,scr[i],d,d2,g);} else snear++;}}
 bool index_check=true;
 template<class F> void run(F rd,const std::vector<int>&f,int count,const int*want,FILE*dump,std::vector<int>*scr=nullptr,int*palout=nullptr,int flags=0){
  static int m[8640];
  for(int i=0;i<5760+count*16;i++)m[i]=rd(i);
  int map[360],pal[48],sat[192]; for(int i=0;i<360;i++)map[i]=rd(0x1c00+i/20*32+i%20);for(int i=0;i<48;i++)pal[i]=rd(0x1f00+i);
  for(int i=0;i<192;i++)sat[i]=rd(0x2000+i);
  if(want)for(int i=0;i<32;i++)if(pal[i]!=want[i])bad++;
  if(dump){auto w=[&](int v){fputc(v>>8,dump);fputc(v&255,dump);};
   w(count|flags);for(int i=0;i<6528;i++)w(i<5760+count*16?m[i]:0xdead);for(int v:map)w(v);for(int i=0;i<32;i++)w(pal[i]);for(int v:sat)w(v);
   for(int i=1;i<16;i++)w(flags?rd(0x1f20+i):0); for(int i=0;i<288;i++)w(flags?rd(0x2400+i):0);}
  if(palout)for(int i=0;i<48;i++)palout[i]=pal[i];
  if(count>most)most=count; int rows[18]={0},tiles=0; int over[23040];for(int&v:over)v=-1;
  for(int n=0,k=0;;){ if(sat[n*4]){int y=(sat[n*4]&0x3ff)-164,x=(sat[n*4+3]&0x1ff)-176,t=sat[n*4+2]&0x7ff;
     int wd=(sat[n*4+1]>>10&3)+1,ln=(sat[n*4+2]>>13&3)*16; if(y<0||x<0||y>136||x+wd*8>160||t!=360+n||n+wd>count){bad++;break;}
     if(++rows[y/8]>16)bad++; tiles+=wd;
     for(int z=0;z<wd;z++,x+=8,t++)for(int p=0;p<64;p++){int c=m[t*16+p/4]>>(12-4*(p%4))&15;if(c)over[(y+p/8)*160+x+p%8]=ln+c;}}
   n=sat[n*4+1]&127; if(!n){ if(tiles!=count)bad++; break;} if(++k>48){bad++;break;}}
  for(int i=0;i<23040;i++){int y=i/160,x=i%160,t=y/8*20+x/8,w=map[t],c=m[(w&0x7ff)*16+(y%8)*2+(x%8)/4]>>(12-4*(x%4))&15;
   int got=over[i]>=0?over[i]:c?((w>>13&3)*16+c):0,e=f[i];
   if(scr)scr->push_back(got); if(!index_check)continue;
   if(got==e)exact++; else {int d[2];for(int b=0;b<2;b++){d[b]=gap(pal[0],pal[e]);for(int k=1;k<16;k++)d[b]=std::min(d[b],gap(pal[b*16+k],pal[e]));}
     int g=gap(pal[got],pal[e]); if(e<16||(got?g!=d[got>>4]:g!=d[0]&&g!=d[1]))bad++;else near++; if(g)off++;}}
 }};
