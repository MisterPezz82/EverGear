// A real game on the whole core. Compares every pixel's original 12-bit colour with the console's.
// argv: +rom=file mask codies frames script(frame+len:keys,...) shots(frame,...) output-prefix
#include "Vtbg.h"
#include "verilated.h"
#include <algorithm>
#include <cstdio>
#include <cstring>
#include <set>
#include <string>
#include <vector>
#include "match.h"
struct S{int f,l,k;};
static int gap(int a,int b){int e=0;for(int s=1;s<12;s+=4)e+=abs((a>>s&7)-(b>>s&7));return e;}
int main(int c,char**v){
 Verilated::commandArgs(c,v); Vtbg t; t.mask=atoi(v[2]);t.codies=atoi(v[3]); int last=atoi(v[4]); std::vector<S> sc; std::set<int> shots;
 for(char*p=strtok(v[5],",");p;p=strtok(0,",")){S s{0,0,0};char k[9];sscanf(p,"%d+%d:%8s",&s.f,&s.l,k);
  for(char*x=k;*x;x++)s.k|=1<<(int)std::string("UDLRAB?S").find(*x);sc.push_back(s);}
 for(char*p=strtok(v[6],",");p;p=strtok(0,","))shots.insert(atoi(p));
 std::string pre=v[7]; FILE*csv=fopen((pre+".csv").c_str(),"w"); fprintf(csv,"frame,colours,shown,mixed,overlays,merged,moved,rounded_only,wrong,worst,midframe\n");
 t.reset=1;t.pad=0;t.ack=0;t.address=0; int live[32]={0}; std::vector<int> cur,done; std::vector<unsigned char> ci,di; long hits=0;
 auto tick=[&]{t.clk=0;t.eval(); if(t.pal_wr)live[t.pal_a]=t.pal_d;
  if(t.probe&&!t.reset){cur.push_back(live[t.probe_index]);ci.push_back(t.probe_index);} t.clk=1;t.eval();
  if(cur.size()==23040){done.swap(cur);cur.clear();di.swap(ci);ci.clear();}};
 auto rd=[&](int a){t.address=a;for(int i=0;i<5;i++)tick();return (int)t.data;};
 for(int i=0;i<600;i++)tick(); t.reset=0; int n=0;
 static int m[6528];
 while(n<last){ while(!t.ready)tick(); n=t.frames;
  int pad=0;for(auto&s:sc)if(n>=s.f&&n<s.f+s.l)pad|=s.k; t.pad=pad;
  if(n>=60&&(n%4==0||shots.count(n))){
   auto o=done; auto ix=di; bool bands=t.bands; int back[144]; int cnt=t.overlays,map[360],pal[48],sat[192];
   for(int i=0;i<5760+cnt*16;i++)m[i]=rd(i); for(int i=0;i<360;i++)map[i]=rd(0x1c00+i/20*32+i%20);
   for(int i=0;i<48;i++)pal[i]=rd(0x1f00+i); for(int i=0;i<cnt*4;i++)sat[i]=rd(0x2000+i);
   for(int y=0;y<144;y++)back[y]=bands?rd(0x1f20+(rd(0x2400+y*2)&15)):pal[0];
   std::vector<int> out(23040); for(int i=0;i<23040;i++){int y=i/160,x=i%160,w=map[y/8*20+x/8],d=m[(w&0x7ff)*16+y%8*2+x%8/4]>>(12-4*(x%4))&15;out[i]=d?pal[(w>>13&3)*16+d]:back[y];}
   for(int s=0,go=cnt;go;){int wd=(sat[s*4+1]>>10&3)+1,y=(sat[s*4]&1023)-164,x=(sat[s*4+3]&511)-176,g=sat[s*4+2]&0x7ff,ln=(sat[s*4+2]>>13&3)*16;for(int z=0;z<wd;z++,x+=8,g++)for(int p=0;p<64;p++){int d=m[g*16+p/4]>>(12-4*(p%4))&15;if(d)out[(y+p/8)*160+x+p%8]=pal[ln+d];} s=sat[s*4+1]&127;go=s;}
   int mixed=0,wrong=0,worst=0,mid=0; std::set<int> a,b; for(int k=0;k<360;k++){int h=0;for(int p=0;p<64;p++){int e=ix[(k/20*8+p/8)*160+k%20*8+p%8];h|=e>15?2:e?1:0;}mixed+=h==3;}
   int moved=0; for(int i=0;i<23040;i++){int e=md(o[i]);a.insert(o[i]);b.insert(out[i]);if(e!=out[i]){wrong++;worst=std::max(worst,gap(e,out[i]));if(ix[i]==16)moved++;if(ix[i]<16||e!=pal[ix[i]])mid++;}}
   fprintf(csv,"%d,%zu,%zu,%d,%d,%d,%d,%d,%d,%d,%d\n",n,a.size(),b.size(),mixed,cnt,mixed-cnt,moved,23040-wrong,wrong,worst,mid);
   if(shots.count(n)){FILE*f=fopen((pre+"-"+std::to_string(n)+".bin").c_str(),"wb");for(int i=0;i<23040;i++){int w[2]={o[i],out[i]};for(int x:w){fputc(x>>8,f);fputc(x&255,f);}fputc(ix[i],f);}fclose(f);}
  }
  t.ack=1;tick();t.ack=0;tick();
 }
 t.final(); fclose(csv); printf("%s done %d dropped %d\n",pre.c_str(),n,t.dropped); return 0;}
