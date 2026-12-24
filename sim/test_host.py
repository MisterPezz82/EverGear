#!/usr/bin/env python3
"""Launcher tests in MAME. The final screen must equal the core's own picture."""
import os,shutil,struct,subprocess,sys,tempfile,zlib
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor

def png(path):
    """Minimal 8-bit RGB/RGBA/palette PNG reader."""
    d=path.read_bytes(); i=8; z=b''; plte=b''
    while i<len(d):
        n,t=struct.unpack('>I4s',d[i:i+8]); c=d[i+8:i+8+n]; i+=n+12
        if t==b'IHDR': w,h,depth,kind,_,_,lace=struct.unpack('>IIBBBBB',c)
        if t==b'PLTE': plte=c
        if t==b'IDAT': z+=c
    assert depth==8 and not lace; bpp={2:3,6:4,3:1}[kind]; raw=zlib.decompress(z); st=w*bpp; up=bytearray(st); rows=[]
    for y in range(h):
        f=raw[y*(st+1)]; r=bytearray(raw[y*(st+1)+1:(y+1)*(st+1)])
        for x in range(st):
            a=r[x-bpp] if x>=bpp else 0; b_=up[x]; c_=up[x-bpp] if x>=bpp else 0
            if f==1: v=a
            elif f==2: v=b_
            elif f==3: v=(a+b_)//2
            elif f==4:
                q=a+b_-c_; v=min((abs(q-a),0,a),(abs(q-b_),1,b_),(abs(q-c_),2,c_))[2]
            else: v=0
            r[x]=(r[x]+v)&255
        rows.append(r); up=r
    def get(x,y):
        o=rows[y][x*bpp:x*bpp+bpp]
        return tuple(plte[o[0]*3:o[0]*3+3]) if kind==3 else tuple(o[:3])
    return w,h,get
b=Path('build').resolve(); app=(b/'app.md').read_bytes(); test=(b/'test.gg').read_bytes()
solid=bytearray(test); solid[0x8000:]=bytes((i*5+(i>>8)*3+1)&255 for i in range(len(test)-0x8000)); test=bytes(solid)
cm=bytearray(test); cm[0x7fe6:0x7fea]=bytes([0x34,0x12,0xcc,0xed])
cmn=bytearray(cm); cmn[0x7fe0]=4; cmn=bytes(cmn)
import random; big=random.Random(1).randbytes(0x100000)
noise=random.Random(2).randbytes(0x100000)
def listed(rom,size):
    """The test game with one word changed so that it matches a listed fingerprint of that size."""
    t=Path('host/sizes_list.h').read_text(); g=lambda k:t.split(k)[1].split('{')[1].split('}')[0]
    ends=[int(v) for v in g('size_end').split(',')]; lst=[int(v,16) for v in g('size_list').split(',') if v.strip()]
    want=lst[ends[size]-1]; h=int(t.split('SIZE_SEED')[1].split()[0],16); r=bytearray(rom); w=lambda a:r[a]<<8|r[a+1]
    for a in [*range(0x7ff0,0x8000,2),0x9de,0x29fe,0x412e]: h=((h<<5|h>>11)+w(a))&65535
    r[0x7980:0x7982]=((want-(h<<5|h>>11))&65535).to_bytes(2,'big'); return bytes(r)
cases=[('sega64',test,3,'ff',{'PRESS':1}),('codies64',bytes(cm),0x103,'00',{'PHASE':50}),('mirrored',test*2,3,'ff',{'PHASE':100}),
 ('setup',test,0x107,'ff',{'MENU':1,'PHASE':150}),('turbo',test,0x207,'ff',{'MENU':1,'TURBO':1}),('quickturbo',test,0x203,'ff',{'TURBO':1}),('japan',test,0x403,'ff',{'JP':1}),
 ('setjapan',test,0x507,'ff',{'MENU':1,'A':1}),('setoverseas',test,0x107,'ff',{'MENU':1,'A':2,'JP':1}),('unknown',bytes(big),31,'ff',{'PHASE':-50}),('listed128',listed(test,2)+noise,7,'00',{}),('listed1m',listed(test,5)+noise,63,'00',{}),('listed4m',listed(test,7)+noise,255,'00',{}),('set4m',test,0xff,'ff',{'MENU':1,'PLAIN':1,'LEFTS':2}),
 *[(f'{k}mix{m}',test,3,'ff',dict(x,MIX=m)) for m in(1,2,3) for k,x in(('',{}),('fade',{}),('swap',{}),('cpu',{'HOLD':1,'MIXN':263}))],
 ('nobezel',test,0x107,'ff',{'MENU':1,'UP':1}),('noisy',test+noise,31,'00',{}),('codiesnoisy',cmn+noise,0x103,'00',{}),('early',test,3,'ff',{'PHASE':-400}),
 ('retry',test,3,'ff',{'BAD':6000}),('badcopy',test,3,'ff',{'BAD':10**9}),('cpucopy',test,3,'ff',{'HOLD':1}),('cpufade',test,3,'ff',{'HOLD':1}),('cpuswap',test,3,'ff',{'HOLD':1}),
 # The recording has the background fade starting and stopping. These stop at different points of it.
 *[(f'fade{w}',test,3,'ff',{'WANT':w}) for w in(24,45,62,70,83,95,110,131)],*[(f'swap{w}',test,3,'ff',{'WANT':w}) for w in(24,45,62,70,83,95,110,131)]]
bezel_pal=[int(v,16) for v in Path('host/bezel.h').read_text().split('bezel_pal[16]={')[1].split('}')[0].split(',')]
W=7416
def frame(raw,k):
    """The picture the console should show, as 9-bit colours, from the recorded data."""
    v=struct.unpack(f'>{W}H',raw[k*2*W:(k+1)*2*W]); n=v[0]; t=v[1:6529]; m=v[6529:6889]; pal=v[6889:6921]; sat=v[6921:7113]; cols=(0,)+v[7113:7128]; bt=v[7128:]
    back=[cols[bt[y*2]&15] if n&256 else pal[0] for y in range(144)]; pal=pal+cols; n&=127
    out=[0]*23040
    for i in range(23040):
        y,x=divmod(i,160); w=m[y//8*20+x//8]; c=t[(w&0x7ff)*16+y%8*2+x%8//4]>>(12-4*(x%4))&15
        out[i]=pal[(w>>13&3)*16+c] if c else back[y]
    s=0
    while n:
        y=(sat[s*4]&1023)-164; x=(sat[s*4+3]&511)-176; g=sat[s*4+2]&0x7ff; ln=(sat[s*4+2]>>13&3)*16
        for z in range((sat[s*4+1]>>10&3)+1):
            for q in range(64):
                c=t[(g+z)*16+q//4]>>(12-4*(q%4))&15
                if c: out[(y+q//8)*160+x+z*8+q%8]=pal[ln+c]
        s=sat[s*4+1]&127
        if not s: break
    return out,n
def tv(get,back,path):
    """The whole television picture, borders included. MAME leaves the borders out, so they are drawn here from the
    backdrop colours the launcher set and when. Returns how many border lines are not black."""
    pal=[tuple(v*255//7 for v in(c>>1&7,c>>5&7,c>>9&7)) for c in bezel_pal]
    now=0; at={}
    for e in back.split()[1:]:
        l,v=e.split(':'); v=int(v,16)
        if int(l)<0: now=v
        else: at[int(l)]=v
    col=lambda v:pal[v&15] if v>>4==3 else (255,0,255)
    for l in sorted(at): now=at[l]           # what holds from the last change round to the first
    rows=[]; bad=0
    for l in[*range(251,262),*range(232)]:
        q=[k for k in at if k<=l]; c=col(at[max(q)] if q else now); bad+=c!=(0,0,0)
        rows.append([c]*13+([get(x,l) for x in range(256)] if l<224 else [c]*256)+[c]*13)
    path.write_bytes(b'P6 282 243 255\n'+b''.join(bytes(v) for r in rows for v in r)); return bad
def go(c):
    name,rom,mode,fill,extra=c; cpu=name.startswith(('cpu','badcopy')); rec=b/('fade.bin' if 'fade' in name else 'swap.bin' if 'swap' in name else 'host.bin'); raw=rec.read_bytes()
    with tempfile.TemporaryDirectory() as t:
        t=Path(t); (t/'a.md').write_bytes((app+rom).ljust(0x200000,bytes.fromhex(fill)))
        env=dict(os.environ,FRAMES=str(rec),SDL_VIDEODRIVER='dummy',SDL_AUDIODRIVER='dummy',**{k:str(v) for k,v in extra.items()})
        r=subprocess.run(['/usr/games/mame','genesis','-cart',str(t/'a.md'),'-video','soft','-window','-sound','none','-skip_gameinfo','-nothrottle','-autoboot_delay','0','-autoboot_script',str(Path('sim/md.lua').resolve()),'-snapshot_directory',str(t),'-seconds_to_run','12','-noreadconfig'],env=env,cwd=t,capture_output=True,text=True,timeout=90)
        s=r.stdout+r.stderr; d={l.split()[0]:l for l in s.splitlines() if l.startswith(('STEP','MODE','LINES','MIXES','BEAM','EDGE','ONPOS','BACK','KEYS','SHOWN','DONE'))}
        why=[]
        if 'SCRIPT ERROR' in s or 'DONE' not in d: print(name,'FAIL',s[-500:]); return False
        if d['MODE']!=f'MODE {mode}': why.append(d['MODE'])
        on0,on1,off0,off1=map(int,d['LINES'].split()[1:])
        if cpu: 
            if not(on0>=30 and on1<=36 and off0>=180): why.append('display lines')
        elif not(19<=on0<=on1<=21 and 198<=off0<=off1<=200 and d['EDGE'] in('EDGE 213 213','EDGE 212 213')): why.append('display lines '+d['EDGE'])
        shown,made,lost=[int(d['DONE'].split()[i]) for i in(5,7,9)]
        if not cpu and (shown<int(extra.get('WANT',120)) or lost): why.append('not 60 Hz')
        if int(d['ONPOS'].split()[2])>(65 if cpu else 45 if 'MIX' in extra else 30): why.append('display on too late in the line')
        if 'MIX' in extra and int(d['MIXES'].split()[1])<(50 if cpu else 5000): why.append('too few wrong readings '+d['MIXES'])
        if name=='sega64' and d['KEYS']!='KEYS 168': why.append(d['KEYS'])
        for q in('play','start'): shutil.copyfile(t/f'{q}.png',b/f'md-{name}-{q}.png')
        w,h,get=png(t/'play.png'); x0=(w-160)//2; assert w==256,w; best=10**9
        tot=len(raw)//(2*W); now=int(d['SHOWN'].split()[1])
        for k in (range(tot) if tot<20 else [(now+q)%tot for q in(-2,-1,0,1)]):
            want,n=frame(raw,k); seen={}; miss=0
            for i,v in enumerate(want):
                g=get(x0+i%160,36+i//160)
                if seen.setdefault(v,g)!=g: miss+=1
            if len(set(seen.values()))!=len(seen): miss+=1
            best=min(best,miss)
        dark=lambda y:all(max(get(x,y))==0 for x in range(w))
        if not cpu:                       # everything round the picture, against the drawing itself
            art=bytes(256*224*3) if name=='nobezel' else (b/'bezel.ppm').read_bytes()[-256*224*3:]; seen={}; miss=0
            for q in range(256*224):
                x,y=q%256,q//256
                if 48<=x<208 and 36<=y<180: continue
                v=art[q*3:q*3+3]; miss+=seen.setdefault(v,get(x,y))!=get(x,y)
            if miss or len(set(seen.values()))!=len(seen): why.append(f'{miss} wrong bezel pixels')
        side=tv(get,d['BACK'],b/f'md-{name}-tv.ppm')
        if side: why.append(f'{side} border lines not black')
        if best: why.append(f'{best} wrong pixels')
        print(name,'PASS' if not why else 'FAIL '+', '.join(why),d['STEP'],d['ONPOS'],d['EDGE'],d['BEAM'],d['LINES'],d['DONE'],'wrong pixels',best,flush=True); return not why
if __name__=='__main__' and len(sys.argv)>1:
    cases=[(f'options{a}',test*4,0x403 if a==1 else 3,'ff',{'MENU':1,'PLAIN':1,'A':a}) for a in range(3)] if sys.argv[1]=='options' else [(f'cpucopy{p}',test,3,'ff',{'HOLD':1,'PHASE':p*100}) for p in range(-80,81,20)]
if __name__=='__main__':
    with ThreadPoolExecutor(12) as p: sys.exit(not all(list(p.map(go,cases))))
