#!/usr/bin/env python3
"""Draws the EverGear bezel after the original handheld, from scratch: a rounded faceplate in a charcoal shell.
256x200 in the 256-wide mode, whose pixels are 8:7 on a television, hole 160x144 at 48,16. Row 0 is console line 20.
Row 0 stays black, because the display switches on there. From row 178 to 192 every row is the plain shell colour: the
launcher switches the display off at row 179 and lets the console's backdrop colour carry on to row 192."""
import sys,math
W,H=256,200
# Mega Drive colours (r,g,b 0-7). 0 is the window, 1 the shell.
PAL=[(0,0,0),(0,0,0),(1,1,1),(2,2,2),(3,3,3),(4,4,4),(5,5,5),(6,6,6),(6,0,1),(0,5,3),(0,2,6),(0,3,2),(7,3,0),(4,1,0),(2,0,0),(7,5,2)]
BLACK,G1,G2,G3,G4,G5,G6,RED,TEAL,BLUE,DTEAL,ORANGE,DORANGE,GLOW,HOT=range(1,16)
GREY=[BLACK,G1,G2,G3,G4,G5,G6]
g=[[BLACK]*W for _ in range(H)]
def path(pts):
    """Closed outline with rounded corners. Each point is x,y,radius."""
    out=[]
    for i,(x,y,r) in enumerate(pts):
        ax,ay,_=pts[i-1]; bx,by,_=pts[(i+1)%len(pts)]
        la,lb=math.hypot(ax-x,ay-y),math.hypot(bx-x,by-y)
        p=(x+(ax-x)*r/la,y+(ay-y)*r/la); q=(x+(bx-x)*r/lb,y+(by-y)*r/lb)
        for k in range(9):
            t=k/8; out.append(((1-t)**2*p[0]+2*t*(1-t)*x+t*t*q[0],(1-t)**2*p[1]+2*t*(1-t)*y+t*t*q[1]))
    return out
def seg(px,py,a,b):
    dx,dy=b[0]-a[0],b[1]-a[1]; l=dx*dx+dy*dy
    t=0 if l==0 else max(0,min(1,((px-a[0])*dx+(py-a[1])*dy)/l))
    return math.hypot(px-a[0]-t*dx,py-a[1]-t*dy)
def signed(px,py,o):
    inside=False; d=1e9
    for i in range(len(o)):
        a,b=o[i-1],o[i]; d=min(d,seg(px,py,a,b))
        if (a[1]>py)!=(b[1]>py) and px<(b[0]-a[0])*(py-a[1])/(b[1]-a[1])+a[0]: inside=not inside
    return -d if inside else d
# Faceplate: a rounded panel, wide at the top, narrowing below the screen, with shell all round it.
panel=path([(4,6,15),(128,5.5,1),(252,6,15),(249,78,45),(222,175,24),(128,175.5,1),(34,175,24),(7,78,45)])
BAY=((0,8,2,10),(12,4,14,6),(3,11,1,9),(15,7,13,5))
def shell(x,y,d):
    """Smooth charcoal: a soft highlight along the top edge, falling away to the lower half."""
    if y==0: return BLACK
    if y==1: return G4
    if y==2: return G3
    if d<1.7: return BLACK                                          # groove round the faceplate
    if d<2.8: return G3 if y<172 else G2                           # its moulded rim
    if y==3 or y<44: return G2                                      # light on the shoulders, dithered out below
    if y<92: return G2 if BAY[y%4][x%4]>=(y-44)/3 else G1
    return G1
for y in range(H):
    for x in range(128):
        d=signed(x+.5,y+.5,panel)
        c=BLACK if d<=.5 else shell(x,y,d)
        g[y][x]=g[y][W-1-x]=c
for y in range(179,H): g[y]=[BLACK]*W                               # the display goes off here
assert set(g[178])=={G1} and set(g[0])=={BLACK}
# Charcoal frame round the screen, with a light lip along the bottom.
for y in range(8,170):
    for x in range(41,215):
        l,t,r,b=x-41,y-8,214-x,169-y; m=min(l,t,r)
        if 47<x<208 and 15<y<160: continue
        if l+t<3 or r+t<3: continue
        c=G1 if m>0 else G2
        if y>=160 or b<10:                                        # lip, cut at the corners
            c=G1
            if y>=161 and l>=(y-160)*.9-1 and r>=(y-160)*.9-1:
                c={161:G3,162:G4,163:G4,164:G3,165:G3,166:G3,167:G2,168:G2,169:G1}[y]
                if l<(y-160)*.9+1 or r<(y-160)*.9+1: c=G2
            elif y>=161: c=BLACK
        g[y][x]=c
for x in range(47,209): g[15][x]=g[160][x]=BLACK
for y in range(15,161): g[y][47]=g[y][208]=BLACK
def blend(x,y,a,ramp):
    i=int(a*(len(ramp))+.5)
    if i>0 and 0<=x<W and 0<=y<H: g[y][x]=ramp[i-1]
def shape(x0,y0,x1,y1,dist,ramp):
    for y in range(int(y0),int(y1)+1):
        for x in range(int(x0),int(x1)+1): blend(x,y,max(0,min(1,.5-dist(x+.5,y+.5))),ramp)
# Three slanted ovals.
for i,ramp in enumerate(([GLOW,RED],[DTEAL,TEAL],[G1,BLUE])):
    cx,cy=14.5+i*9,17; a=math.radians(-52)
    def oval(x,y):
        u=(x-cx)*math.cos(a)+(y-cy)*math.sin(a); v=-(x-cx)*math.sin(a)+(y-cy)*math.cos(a)
        return (math.hypot(u/7.2,v/2.9)-1)*2.9
    shape(cx-9,cy-9,cx+9,cy+9,oval,ramp)
# Lettering as slanted strokes on a 7x10 grid.
L={'E':[[(6,0),(0,0),(0,10),(6,10)],[(0,5),(5,5)]],'V':[[(0,0),(2.6,10),(3.4,10),(6.4,0)]],
   'R':[[(0,10),(0,0),(4.5,0),(6,1.5),(6,4),(4.5,5.5),(0,5.5)],[(3,5.5),(6.2,10)]],
   'G':[[(6,1.6),(4.5,0),(1.5,0),(0,1.8),(0,8.2),(1.5,10),(4.5,10),(6,8.4),(6,5.4),(3.4,5.4)]],
   'A':[[(0,10),(2.7,0),(3.3,0),(6,10)],[(1.2,6.8),(5,6.8)]],
   'P':[[(0,10),(0,0),(4.5,0),(6,1.5),(6,4.2),(4.5,5.7),(0,5.7)]],
   'O':[[(1.5,0),(4.5,0),(6,1.8),(6,8.2),(4.5,10),(1.5,10),(0,8.2),(0,1.8),(1.5,0)]]}
def word(x,y,s,sx=1.0,sy=1.0,w=1.05):
    for ch in s:
        ss=[]
        for st in L[ch]:
            q=[(x+a*sx+(10-b)*sy*.18,y+b*sy) for a,b in st]; ss+=list(zip(q,q[1:]))
        shape(x-2,y-2,x+6*sx+4,y+10*sy+2,lambda px,py:min(seg(px,py,a,b) for a,b in ss)-w,[G1,G3,G5,G6])
        x+=6*sx+2.7
word(10,28,'EVER',.62,1.02,1.0); word(12,42,'GEAR',.62,1.02,1.0)
word(218,24,'PRO',.95,1.15,1.35)
F=dict(P='75744',O='75557',R='75765',T='72222',A='75755',B='65756',L='44447',E='74747',V='55552',I='72227',D='65556',G='74557',M='57755',S='74717',Y='55222',W='55775')
def small(x,y,s,c):
    for ch in s:
        if ch!=' ':
            for r,row in enumerate(F[ch]):
                for b in range(3):
                    if int(row)>>(2-b)&1: g[y+r][x+b]=c
        x+=4
for i,t in enumerate(('PORTABLE','VIDEO','GAME','SYSTEM')): small(216,41+i*7,t,DTEAL)
lamp=lambda x,y:math.hypot((x-27)*1.14,y-66)
for y in range(56,79):                                            # lamp and its glow
    for x in range(16,39):
        d=lamp(x+.5,y+.5)
        c=HOT if d<1.6 else ORANGE if d<3.4 else DORANGE if d<4.6 else GLOW if d<6.3 or (d<9.5 and (x+y)%2==0) else None
        if c: g[y][x]=c
small(18,78,'POWER',G5)
for y in range(16,160):
    for x in range(48,208): g[y][x]=0
if len(sys.argv)>2:                                                # the console's whole picture, to check against
    with open(sys.argv[2],'wb') as f:
        f.write(b'P6 256 224 255\n'+b''.join(bytes(v*255//7 for v in PAL[g[y-20][x] if 0<=y-20<H else BLACK]) for y in range(224) for x in range(256)))
black=((BLACK,)*8,)*8; tiles=[black];index={black:0};cells=[]    # tile 0 fills the rest of the screen
for ty in range(H//8):
    for tx in range(W//8):
        t=tuple(tuple(g[ty*8+r][tx*8:tx*8+8]) for r in range(8))
        if 0 in (v for r in t for v in r): cells.append(None); continue
        if t not in index:
            n=len(tiles);tiles.append(t)
            h=tuple(r[::-1] for r in t)
            for f,v in ((0x1800,h[::-1]),(0x1000,t[::-1]),(0x800,h),(0,t)): index[v]=f|n
        cells.append(index[t])
runs=[]
for c in cells:                                  # count, cell; 0xffff is the window
    v=0xffff if c is None else c
    if runs and runs[-1][1]==v and runs[-1][0]<900: runs[-1][0]+=1
    else: runs.append([1,v])
with open(sys.argv[1],'w') as f:
    f.write('/* Made by tools/bezel.py */\n#define BEZEL_TILES %d\nstatic const u16 bezel_pal[16]={%s};\n'%(len(tiles),','.join('0x%03x'%(b<<9|gr<<5|r<<1) for r,gr,b in PAL)))
    f.write('static const u32 bezel_tiles[]={%s};\n'%','.join('0x'+''.join('%x'%v for v in r) for t in tiles for r in t))
    f.write('static const u16 bezel_map[]={%s,0};\n'%','.join('%d,0x%x'%tuple(r) for r in runs))
print('tiles',len(tiles),'bytes',len(tiles)*32+len(runs)*4)
