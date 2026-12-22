#!/usr/bin/env python3
"""Draws the EverGear loading screen (160x144, in the style of EverBoy's) and packs the font.
usage: splash.py host/font.h host/splash.h [preview.png]"""
import re,sys
PAL='001 112 123 236 357 577 777 077 047 704 725 740 760 775 315 213'.split()
W,H=160,144
pic=[bytearray(W) for _ in range(H)]
def box(x,y,w,h,c,p=pic):
    for line in p[y:y+h]: line[x:x+w]=bytes([c])*w
def star(x,y,c):
    box(x+3,y,1,7,c);box(x,y+3,7,1,c);box(x+2,y+2,3,3,c);box(x+3,y+3,1,1,6)
for tx,ty in [(1,0),(19,5),(0,5),(15,0),(0,13),(19,16),(19,10),(0,16)]: star(tx*8,ty*8,4 if ty%2 else 10)
for tx,ty in [(4,0),(3,5),(16,5),(12,0),(9,0),(6,13),(13,13),(18,13),(4,17),(12,17)]: box(tx*8+2,ty*8+2,2,2,3)
# Speed streaks either side.
for side in (0,1):
    for x,y,w,c in [(20,18,16,8),(8,24,28,4),(24,30,12,10)]: box(W-x-w if side else x,y,w,2,c)
# The handheld: a wide body with a screen for a face, a pad on the left and two buttons on the right.
def body(i,c):
    X0,Y0,X1,Y1=44+i,7+i,116-i,48-i
    for y in range(Y0,Y1):
        k=min(y-Y0,Y1-1-y); inset=[5,3,2,1,1][k] if k<5 else 0
        box(X0+inset,y,X1-X0-2*inset,1,c)
body(0,3); body(1,5); body(2,4)
box(50,9,60,1,6); box(48,11,1,20,6)                              # highlights
box(48,43,64,2,3); box(52,45,56,1,3)                              # lower edge in shade
box(60,11,40,32,3); box(61,12,38,30,1); box(63,14,34,26,0); box(63,14,34,2,2)   # screen
for x in (70,86):                                                  # eyes
    box(x,20,4,7,7);box(x+1,20,2,1,5);box(x,20,2,2,6);box(x+1,26,2,1,8)
for x in (65,90): box(x,29,5,2,10)                                 # cheeks
box(76,29,2,2,6);box(82,29,2,2,6);box(78,31,4,2,6)
box(51,20,3,9,1);box(48,23,9,3,1);box(51,21,3,1,2);box(52,24,1,1,3)   # pad
for x,y,c in ((102,24,9),(107,19,11)): box(x+1,y,3,5,c);box(x,y+1,5,3,c);box(x+1,y+1,1,1,13 if c==11 else 10)
for i in range(3): box(49+i*2,34,1,5,3)                            # speaker
for i,c in enumerate((9,7,8)): box(103+i*3,12,2,2,c)
box(108,35,2,2,12)                                                 # power lamp
# Lettering, slanted, with an extruded violet edge.
G={'E':[31,16,16,30,16,16,31],'V':[17,17,17,17,17,10,4],'R':[30,17,17,30,20,18,17],'G':[15,16,16,19,17,17,15],'A':[14,17,17,31,17,17,17]}
for d in (3,2,1,0):
    for j,ch in enumerate('EVERGEAR'):
        for y in range(21):
            if d: c=14 if j<4 else 9
            elif j<4: c=6 if y<9 else 5 if y<12 else 7 if y<18 else 4
            else: c=13 if y<3 else 12 if y<11 else 11 if y<18 else 10
            for x in range(5):
                if G[ch][y//3]&(16>>x): box(2+j*19+(20-y)//4+x*3,54+y+d,4,1,c)
# Track cells: empty, lit, and rails either end.
def chip(c,d,e):
    q=[bytearray(8) for _ in range(8)]; box(0,1,7,6,d,q);box(1,1,5,1,c,q);box(1,2,5,4,e,q); return q
EMPTY,LIT=chip(3,2,1),chip(6,8,7)
BARY=12
box(0,BARY*8,W,8,0)
def put(q,cx,cy):
    for r in range(8): pic[cy*8+r][cx*8:cx*8+8]=q[r]
for x in range(2,18): put(EMPTY,x,BARY)
# The egg: 16x16, speckled. Frames: upright, leaning each way, cracked.
def egg(lean,crack=0):
    q=[bytearray(16) for _ in range(16)]
    for y in range(16):
        for x in range(16):
            u=x-7.5-lean*(7.5-y)*.28; v=y-8.6
            r=(5.6 if v>0 else 5.6+v*.16); s=6.6 if v>0 else 8.4
            e=(u/r)**2+(v/s)**2
            if e<=1: q[y][x]=3 if e>.80 else 13 if (u+1.5)**2+(v+2)**2<16 else 5 if u+v>4 else 6
    for x,y,c in ((5,6,10),(10,8,7),(6,11,12),(9,4,7),(10,12,10),(8,9,12)):
        X=int(x+lean*(7.5-y)*.28+.5)
        for a in (0,1):
            if q[y][X+a] not in (0,3): q[y][X+a]=c
    if crack:
        for x in range(16):
            y=8+(x%4 if x%4<3 else 1)
            if q[y][x]: q[y][x]=0
            if crack>1 and q[y-1][x] and y>1: q[y-1][x]=12
    return q
EGGS=[egg(0),egg(1),egg(0),egg(-1),egg(0,1),egg(0,2)]
# The turbo button: 128x24 at column 2, row 13, off and on.
G|={'T':[31,4,4,4,4,4,4],'U':[17,17,17,17,17,17,14],'B':[30,17,17,30,17,17,30],'O':[14,17,17,17,17,17,14],'F':[31,16,16,30,16,16,16],'N':[17,25,25,21,19,19,17]}
def turbo(on):
    q=[bytearray(128) for _ in range(24)]
    edge,fill,top,low=(12,9,13,11) if on else (4,2,5,3)
    for y in range(1,23):
        k=min(y-1,22-y); inset=[4,2,1,1][k] if k<4 else 0
        box(inset,y,128-2*inset,1,edge,q)
        if 2<y<21: box(max(2,inset+1),y,128-2*max(2,inset+1),1,fill,q)
    box(6,2,116,1,top,q); box(6,21,116,1,low,q)
    for y in range(16):                                            # the B button
        w=[3,5,6,7,7,8,8,8,8,8,8,7,7,6,5,3][y]; box(13-w,4+y,2*w,1,6 if on else 3,q)
        if 0<y<15: box(13-w+1,4+y,2*w-2,1,1,q)
    def word(s,x,y,kx,c,shade,gap=2):
        for ch in s:
            for r in range(14):
                for b in range(5):
                    if G[ch][r//2]&(16>>b):
                        if shade is not None: box(x+b*kx+1,y+r+1,kx,1,shade,q)
            for r in range(14):
                for b in range(5):
                    if G[ch][r//2]&(16>>b): box(x+b*kx,y+r,kx,1,c(r),q)
            x+=5*kx+gap
    for r in range(7):
        for b in range(5):
            if G['B'][r]&(16>>b): box(11+b,9+r,1,1,13 if on else 6,q)
    word('TURBO',23,5,2,(lambda r:6) if on else (lambda r:5),1)
    word('ON' if on else 'OFF',93 if on else 88,5,2,(lambda r:13) if on else (lambda r:4),1,1)
    return q
TURBO=[turbo(0),turbo(1)]
if len(sys.argv)>3:
    from PIL import Image
    def frame(n,sprite,pos,lit,wink=False):
        p=[bytearray(r) for r in pic]
        for x in range(2,2+lit):
            for r in range(8): p[BARY*8+r][x*8:x*8+8]=LIT[r]
        for y in range(16):
            for x in range(16):
                if sprite[y][x]: p[BARY*8-15+y][pos+x]=sprite[y][x]
        return p
    fr=[frame(0,EGGS[0],10,0),frame(1,EGGS[1],70,8),frame(2,EGGS[4],134,16)]
    im=Image.new('RGB',(W*3,H)); im.putdata([tuple(int(c)*36 for c in PAL[v]) for y in range(H) for f in fr for v in f[y]])
    im.resize((W*9,H*3),0).save(sys.argv[3])
# Pack. Shared patterns are kept once, flips included.
tiles=[];index={}
def add(t):
    t=tuple(bytes(r) for r in t)
    if t not in index:
        n=len(tiles); tiles.append(t); h=tuple(r[::-1] for r in t)
        for f,v in ((0x1800,h[::-1]),(0x1000,t[::-1]),(0x800,h),(0,t)): index[v]=f|n
    return index[t]
def cut(p,x,y): return [p[y+r][x:x+8] for r in range(8)]
blank=add([bytes(8)]*8)
cells=[add(cut(pic,x*8,y*8)) for y in range(18) for x in range(20)]
lit=add(LIT)
for x in (70,86): box(x,20,4,7,0);box(x,23,4,2,7)
WC=[(c,r) for r in (2,3) for c in (8,9,10,11)]
wink=[add(cut(pic,c*8,r*8)) for c,r in WC]
tc=[add([q[y+r][x:x+8] for r in range(8)]) for q in TURBO for y in (0,8,16) for x in range(0,128,8)]
base=len(tiles)
for q in EGGS:                                                    # sprite order: down, then across
    if q is EGGS[2]: continue
    for x in (0,8):
        for y in (0,8): tiles.append(tuple(bytes(r) for r in cut(q,x,y)))
runs=[]
for v in cells:
    if runs and runs[-1][1]==v: runs[-1][0]+=1
    else: runs.append([1,v])
font=[int(w,16) for w in re.findall(r'0x([0-9a-fA-F]+)',open(sys.argv[1]).read())]
assert len(font)==2048 and all(w>>s&15 in (0,15) for w in font for s in (0,4,8,12))
rows=[sum(((font[i]<<16|font[i+1])>>(4*b)&1)<<b for b in range(8)) for i in range(0,2048,2)]
for r in range(8): rows[60*8+r]=int(f'{rows[62*8+r]:08b}'[::-1],2)   # '<' is '>' mirrored
used=range(32*8,96*8)
md=lambda s:int(s[2])<<9|int(s[1])<<5|int(s[0])<<1
arr=lambda t,n,d:'static const %s %s[]={%s};\n'%(t,n,','.join(map(str,d)))
with open(sys.argv[2],'w',newline='\n') as f:
    f.write('/* Made by tools/splash.py. The font is one bit a pixel, characters 32-95. */\n')
    f.write(arr('u8','font_bits',[rows[i] for i in used])+arr('u16','splash_pal',[md(p) for p in PAL])
        +'static const u32 splash_tiles[]={%s};\n'%','.join('0x'+''.join('%x'%v for v in r) for t in tiles for r in t)
        +arr('u16','splash_map',[v for r in runs for v in r]+[0])+arr('u16','turbo_cells',tc)+arr('u16','wink_cells',wink)+arr('u16','open_cells',[cells[r*20+c] for c,r in WC])
        +'#define SPLASH_TILES %d\n#define EGG_TILE %d\n#define LIT_CELL %d\n#define BAR_ROW %d\n'%(len(tiles),base,lit,BARY))
print('splash tiles',len(tiles),'bytes',len(tiles)*32+len(runs)*4+512)
