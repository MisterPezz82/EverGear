// Real scenes, recorded from an emulator, through the picture store alone. Each is a picture of entry numbers and the palette
// writes with their lines. Shown four times over, and the last is checked against the original's colours.
#include "Vgg_frame.h"
#include <algorithm>
#include <map>
#include <string>
#include "check.h"
#include "match.h"
#ifdef V13
#define SWAPS(t) 0
#else
#define SWAPS(t) t.swaps
#endif
int main(int c,char**v){ FILE*in=fopen(v[1],"r"); if(!in)return 2; char name[64]; int nev,rc=0;
 while(fscanf(in,"%63s %d",name,&nev)==2){ Vgg_frame t; t.reset=1;t.pix=0;t.release_buf=0;t.pal_wr=0;t.tall=0;t.address=0;
  auto tick=[&]{t.clk=0;t.eval();t.clk=1;t.eval();}; auto rd=[&](int a){t.address=a;for(int i=0;i<5;i++)tick();return (int)t.data;};
  int start[32]; for(int&x:start)if(fscanf(in,"%d",&x)!=1)return 2; std::vector<int> ev(nev*3); for(int&x:ev)if(fscanf(in,"%d",&x)!=1)return 2;
  std::vector<int> f(23040),truth(23040); for(int&x:f)if(fscanf(in,"%d",&x)!=1)return 2;
  int live[32]; auto put=[&](int i,int d){t.pal_wr=1;t.pal_a=i;t.pal_d=d;tick();t.pal_wr=0;live[i]=md(d);};
  for(int i=0;i<9;i++)tick();t.reset=0; Check k; int wrong=0; std::map<std::string,int> h;
  for(int r=0;r<5;r++){ for(int i=0;i<32;i++){put(i,start[i]);for(int n=0;n<5;n++)tick();} size_t e=0;
   for(int y=0;y<262;y++)for(int xn=0;xn<342;xn++){ int x=xn<24?488+xn:xn<320?xn-24:146+xn;  if(e<ev.size()&&ev[e]<=y&&x%48==20){put(ev[e+1],ev[e+2]);e+=3;}
     bool a=x>=49&&x<=208&&y>=24&&y<168; int i=(y-24)*160+x-49; t.x=x;t.y=y;t.index=a?f[i]:9; if(a)truth[i]=live[f[i]];
     for(int n=0;n<2;n++)tick();t.pix=1;tick();t.pix=0;tick();tick();}
   if(!t.ready){printf("no picture\n");return 1;}
   if(r==4){ std::vector<int> scr;int pal[48]; k.index_check=false;k.run(rd,f,t.overlays,nullptr,nullptr,&scr,pal);
     int back[144]; for(int y=0;y<144;y++)back[y]=t.bands?rd(0x1f20+(rd(0x2400+y*2)&15)):pal[0];
     FILE*o=c>3?fopen((std::string(v[3])+name+".pic").c_str(),"wb"):nullptr;
     for(int i=0;i<23040;i++){int g=scr[i]?pal[scr[i]]:back[i/160]; if(o){fputc(g>>8,o);fputc(g&255,o);} if(g!=truth[i]){wrong++;char b[64];snprintf(b,64,"e%d %03x shown %03x",f[i],truth[i],g);h[b]++;}} if(o)fclose(o); }
   if(r<4){t.release_buf=1;tick();t.release_buf=0;tick();} }
  printf("%s %s wrong %d overlays %d\n",name,SWAPS(t)?"swaps":t.bands?"bands":"plain",wrong,t.overlays); if(c>2)for(auto&q:h)if(q.second>=atoi(v[2]))printf("   %s x%d\n",q.first.c_str(),q.second); }
 return rc;}
