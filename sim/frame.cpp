// The picture store alone, fed random palettes and very mixed pictures.
#include "Vgg_frame.h"
#include <algorithm>
#include "check.h"
#include "match.h"
int main(){Vgg_frame t;Check c;srand(5);long over=0;t.reset=1;t.pix=0;t.release_buf=0;t.pal_wr=0;t.tall=0;t.address=0;
 auto tick=[&]{t.clk=0;t.eval();t.clk=1;t.eval();};
 auto rd=[&](int a){t.address=a;for(int i=0;i<5;i++)tick();return (int)t.data;};
 for(int i=0;i<9;i++)tick();t.reset=0;
 for(int k=0;k<60;k++){int want[32];
  for(int i=0;i<32;i++){int v=rand()&4095;t.pal_wr=1;t.pal_a=i;t.pal_d=v;tick();want[i]=md(v);}t.pal_wr=0;
  std::vector<int> f(23040);int kind=k%6;
  for(int y=0;y<144;y++)for(int x=0;x<160;x++){int r=rand(),tl=y/8*20+x/8;f[y*160+x]=kind==0?r&31:kind==1?(r&15)|((tl*7+k)%5?0:16):kind==2?r&15:kind==3?16|(r&15):kind==4?(tl%9==0?r&31:r&15):(tl%4==0?r&31:0);}
  for(int y=0;y<262;y++)for(int xn=0;xn<342;xn++){ int x=xn<24?488+xn:xn<320?xn-24:146+xn; t.x=x;t.y=y;bool in=x>=49&&x<=208&&y>=24&&y<168;t.index=in?f[(y-24)*160+x-49]:9;
    for(int i=0;i<2;i++)tick(); t.pix=1;tick();t.pix=0;tick();tick();}
  if(!t.ready){printf("no frame\n");return 1;}
  if(t.overlays==48)over++;
  c.run(rd,f,t.overlays,want,nullptr); t.release_buf=1;tick();t.release_buf=0;tick();}
 // One entry changing down the picture: which one, whether entry 16 matches it, how many pictures it goes on for and then rests.
 int live[32]={0}; long before=c.bad; auto put=[&](int i,int v){t.pal_wr=1;t.pal_a=i;t.pal_d=v;for(int n=0;n<3;n++)tick();t.pal_wr=0;for(int n=0;n<4;n++)tick();live[i]=md(v);};
 struct Seg{int e,pair,on,rest;} segs[]={{0,0,8,36},{5,0,8,4},{0,1,8,3},{15,0,7,34},{1,0,1,4},{9,0,6,0},{0,0,6,2}}; int still=0; long shown=0;
 for(auto&g:segs)for(int j=0;j<g.on+g.rest;j++){
  for(int i=0;i<32;i++)put(i,rand()&4095); if(g.pair)put(16,0),put(0,0);
  int cols[12];for(int&v:cols)v=rand()&4095; if(g.pair)cols[0]=0;
  std::vector<int> f(23040),truth(23040);int kind=j%5;
  for(int y=0;y<144;y++)for(int x=0;x<160;x++){int r=rand(),tl=y/8*20+x/8;f[y*160+x]=kind==0?r&31:kind==1?(r&15)|((tl*7+j)%5?0:16):kind==2?((r&3)?g.e:r&15):kind==3?16|(r&15):(tl%4==0?r&31:g.e);}
  bool on=j<g.on;
  for(int y=0;y<262;y++)for(int xn=0;xn<342;xn++){ int x=xn<24?488+xn:xn<320?xn-24:146+xn; t.x=x;t.y=y;bool in=x>=49&&x<=208&&y>=24&&y<168;int i=(y-24)*160+x-49;t.index=in?f[i]:9;
   if(on&&x==250&&y>=24&&y<167&&y%7==0){int v=cols[y/7%12];put(g.e,v);if(g.pair)put(16,v);}
   if(in)truth[i]=live[f[i]];
   for(int n=0;n<2;n++)tick();t.pix=1;tick();t.pix=0;tick();tick();}
  if(!t.ready){printf("no frame\n");return 1;}
  still=on?0:still+1; bool b=t.bands; if(b)shown++;
  if(g.on>1&&on&&j>=2&&!b){printf("changes not followed\n");c.bad++;}
  if(still>33&&b){printf("still following\n");c.bad++;}
  if(b&&(!on||j>=2))c.run_bands(rd,f,truth,t.overlays,nullptr);
  else if(!b){if(on){int w[32];for(int i=0;i<32;i++)w[i]=live[i];c.run(rd,f,t.overlays,w,nullptr);}else c.run(rd,f,t.overlays,live,nullptr);}
  t.release_buf=1;tick();t.release_buf=0;tick();}
 printf("store: line colours: pictures %ld exact %ld near %ld bad %ld\n",shown,c.fexact,c.fnear,c.bad-before); if(!shown)return 1;
 // Colours swapped once or twice down the picture, each swap spread over a few lines.
 before=c.bad; long none=0;
 for(int g=0;g<18;g++){ unsigned mask=0; while(__builtin_popcount(mask)<2)mask=rand()&(g%3?0xffff:0x3ff8);
  if(g%5==2)mask|=0x20000u<<rand()%15; if(g>=16)mask=g==16?0x81000000:0x40000; /* some of 16-31 too, or only those */ int two=g&1; int at1=20+rand()%50,at2=at1+9+rand()%50;
  for(int j=0;j<(g%4==3?40:9);j++){ bool on=j<8; std::vector<int> f(23040),truth(23040);
   int A[32],B[32],D[32]; for(int i=0;i<32;i++){int v=rand()&4095;A[i]=v;B[i]=mask>>i&1?rand()&4095:v;D[i]=(mask>>i&1)&&(i>15||i%4!=1)?v:B[i];}
   for(int i=0;i<32;i++)put(i,A[i]);
   int span=1+rand()%7,kind=j%4; std::vector<int> when(32); {int o=0,k=0;for(int i=0;i<32;i++)if(mask>>i&1)k++;int m=0;for(int i=0;i<32;i++)if(mask>>i&1)when[i]=m++*span/k;(void)o;}
   for(int y=0;y<144;y++)for(int x=0;x<160;x++){int r=rand(),tl=y/8*20+x/8,v=r%14; if(!on&&r%50==0)v=r&15; // 14 entries leave room for a changed third zone
     bool edge=(y/8>=at1/8&&y/8<=(at1+7)/8)||(two&&y/8>=at2/8&&y/8<=(at2+7)/8);
     f[y*160+x]=edge&&tl%20>8?1+(tl%2):kind==0?v:kind==1?(tl%5==0?16|(r&15):v):kind==2?(tl%7==0&&(r&4)?16|(r&15):v):(tl%9==0?16|(r&15):v);}
   for(int y=0;y<262;y++)for(int xn=0;xn<342;xn++){ int x=xn<24?488+xn:xn<320?xn-24:146+xn; t.x=x;t.y=y;bool in=x>=49&&x<=208&&y>=24&&y<168;int i=(y-24)*160+x-49;t.index=in?f[i]:9;
    if(on&&(x==215||x==500))for(int e=0;e<32;e++)if(mask>>e&1){ // at the end of the line before, or just before the line itself, where the counters have wrapped
     int l=x==215?y-23:y-24; if((x==500)!=((e+g)%3==0))continue;
     if(l==at1+when[e])put(e,B[e]); if(two&&l==at2+when[e])put(e,D[e]); }
    if(in)truth[i]=live[f[i]];
    for(int n=0;n<2;n++)tick();t.pix=1;tick();t.pix=0;tick();tick();}
   if(!t.ready){printf("no frame\n");return 1;}
   if(j>=2&&on&&!t.swaps)none++;
   if(t.swaps&&(j>=2||!on)){long b=c.bad;c.run_swaps(rd,f,truth,t.overlays,false);if(c.bad!=b)printf("swap test %d picture %d mask %04x at %d %d span %d kind %d: bad %ld overlays %d\n",g,j,mask,at1,two?at2:-1,span,kind,c.bad-b,t.overlays);}
   t.release_buf=1;tick();t.release_buf=0;tick();}}
 printf("store: swaps: pictures %ld exact %ld near %ld bad %ld not followed %ld\n",c.swapped,c.sexact,c.snear,c.bad-before,none); if(!c.swapped||none)return 1;
 printf("store: exact %ld near %ld (%ld off colour) bad %ld overlays max %d full %ld dropped %d\n",c.exact,c.near,c.off,c.bad,c.most,over,t.dropped);
 return c.bad||t.dropped||c.most!=48||!c.near;}
