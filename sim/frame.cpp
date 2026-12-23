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
  for(int y=0;y<262;y++)for(int x=0;x<342;x+=1){t.x=x;t.y=y;bool in=x>=49&&x<=208&&y>=24&&y<168;t.index=in?f[(y-24)*160+x-49]:9;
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
  for(int y=0;y<262;y++)for(int x=0;x<342;x++){t.x=x;t.y=y;bool in=x>=49&&x<=208&&y>=24&&y<168;int i=(y-24)*160+x-49;t.index=in?f[i]:9;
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
 printf("store: exact %ld near %ld (%ld off colour) bad %ld overlays max %d full %ld dropped %d\n",c.exact,c.near,c.off,c.bad,c.most,over,t.dropped);
 return c.bad||t.dropped||c.most!=48||!c.near;}
