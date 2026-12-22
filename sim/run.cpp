// Whole core with its refresh lock. Arguments: pictures, dump file, console clock error in ppm, first sync error in lines.
// The host works like the launcher: it writes sync as its picture ends, up to 0.3 lines late, expects a new
// picture there every time, and keeps the page for 218 lines.
#include "Vtb.h"
#include <algorithm>
#include "check.h"
int main(int argc,char**argv){
  Vtb t; int want=atoi(argv[1]); FILE*dump=argc>2?fopen(argv[2],"wb"):nullptr; Check c; std::vector<int> cur,last,held; bool was=false;
  t.reset=1;t.clear=1;t.sync=0;t.pad=0;t.ack=0;t.address=0; long n=0,refresh=0,empty=0; int seen=0,amin=0,amax=0;
  auto tick=[&]{t.clk=0;t.eval(); if(t.probe&&!t.reset)cur.push_back(t.probe_index);
    t.clk=1;t.eval();n++; if(t.left<amin)amin=t.left;if(t.left>amax)amax=t.left;
    if(cur.size()==23040){last=cur;cur.clear();}};
  auto rd=[&](int a){t.address=a;for(int i=0;i<5;i++)tick();return (int)t.data;};
  double ppm=argc>3?atof(argv[3]):0; long shift=argc>4?atol(argv[4]):0;
  const double refresh_clocks=262*3420/53.693175*42.96875*(1+ppm/1e6); const long line=2736;
  for(int i=0;i<9;i++)tick(); t.clear=0; while(!t.stall)tick();
  for(int i=0;i<5000;i++)tick(); if(!t.stall||t.line!=171){printf("did not wait\n");return 1;}
  t.sync=1;tick();t.sync=0; for(int i=0;i<200;i++)tick(); t.reset=0;
  double at=n+refresh_clocks+shift*line; long lo=999,hi=0; srand(1); std::vector<std::vector<int>> q; int f0=t.frames;
  while(seen<want){
    long start=(long)at+rand()%820; while(n<start)tick(); at+=refresh_clocks; refresh++;
    t.sync=1;tick();t.sync=0; int past=(t.line>=469?t.line-250:t.line)-171; if(refresh>1||!shift){lo=std::min<long>(lo,past);hi=std::max<long>(hi,past);}
    if(!t.ready){empty++;if(empty>5)break;continue;}
    held=last; c.run(rd,held,t.overlays,nullptr,seen>=want-12?dump:nullptr);
    if(seen==want-1){FILE*o=fopen("frame.txt","w");for(int i=0;i<32;i++)fprintf(o,"%d ",rd(0x1f00+i));fprintf(o,"\n");for(int v:held)fprintf(o,"%d ",v);fclose(o);}
    while(n<start+218*line)tick();
    t.ack=1;tick();t.ack=0;tick();seen++;
  }
  if(dump)fclose(dump);
  printf("console clock %+.0f ppm, first sync %+ld lines: picture ready %ld to %ld lines past target, refreshes %ld shown %d empty %ld dropped %d exact %ld near %ld (%ld off colour) bad %ld overlays %d audio %d..%d\n",ppm,shift,lo,hi,refresh,seen,empty,t.dropped,c.exact,c.near,c.off,c.bad,c.most,amin,amax);
  return !(seen==want&&!c.bad&&!t.dropped&&!empty&&amax>amin);
}
