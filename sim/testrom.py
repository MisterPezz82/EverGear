#!/usr/bin/env python3
"""Self-authored Game Gear test program. No commercial data."""
import sys
FADE=len(sys.argv)>3 and sys.argv[3]=='fade'; SWAP=len(sys.argv)>3 and sys.argv[3]=='swap'
#  # the background colour changes down the picture, for 32 pictures of every 64
c=bytearray(b'\xf3\x31\xf0\xdf\xc3\x80\x00'); c+=bytes(0x80-len(c)); lab={}; fix=[]
def b(*v): c.extend(v)
def L(n): lab[n]=len(c)
def jr(op,n): b(op,0); fix.append((len(c)-1,n))
def ld(op,n): b(op,0,0); fix.append((len(c)-2,n,1))
def addr(v): b(0x3e,v&255,0xd3,0xbf,0x3e,v>>8,0xd3,0xbf)      # ld a / out (bf)
def block(src,n):                                              # n bytes to the data port
    ld(0x21,src); b(0x11,n&255,n>>8); k=f'l{len(c)}'; L(k); b(0x7e,0xd3,0xbe,0x23,0x1b,0x7a,0xb3); jr(0x20,k)
regs=[0x06,0xa0,0xff,0xff,0xff,0xff,0xfb,0x00,0,0,0xff]        # display off while loading
for i,v in enumerate(regs): addr(0x8000|i<<8|v)
addr(0x4000); block('tiles',32*40)
addr(0x7800); block('map',32*28*2)
addr(0x7f00); block('spry',9)
addr(0x7f80); block('sprx',16)
addr(0xc000); block('pal',64)
addr(0x81e0)
for v in (0x8e,0x0f,0x90): b(0x3e,v,0xd3,0x7f)                 # one PSG tone
L('loop')
if SWAP:                                                       # wait for a line in the border, write seven entries, and again further down
    b(0x3a,0x00,0xc0,0xe6,0x20); jr(0x28,'noswap')
    for line,src in((66,'sw1'),(112,'sw0')):
        k=f'w{line}'; L(k); b(0xdb,0x7e,0xfe,line); jr(0x20,k)
        addr(0xc006); ld(0x21,src); b(0x01,0xbe,14,0xed,0xb3)  # otir
    L('noswap')
if FADE:
    b(0xdb,0x7e,0xe6,0xf0,0x47,0x3a,0x00,0xc0,0xe6,0x20); jr(0x20,'on'); b(0x06,0); L('on'); addr(0xc000); b(0x78,0xd3,0xbe,0x3e,0x0f,0xd3,0xbe)
b(0xdb,0xbf,0xb7); jr(0x28,'loop'); b(0xfa); fix.append((len(c),'vb',1)); b(0,0); jr(0x18,'loop')
L('vb'); b(0x21,0x00,0xc0,0x34,0x7e,0xd3,0xbf,0x3e,0x88,0xd3,0xbf)  # inc (c000), scroll X
b(0xdb,0x00,0xe6,0x80,0x57,0xdb,0xdc,0xe6,0x3f,0xb2,0x32,0x01,0xc0) # Start | pad -> c001
b(0x57); addr(0x7f80)                                          # sprite 0 x follows buttons
b(0x7a,0xe6,0x7f,0xc6,0x30,0xd3,0xbe); jr(0x18,'loop')
L('tiles')
for i in range(32):                                            # tile i: solid colour i&15
    for r in range(8): b(*[255 if (i&15)>>p&1 else 0 for p in range(4)])
for i in range(8):                                             # patterned
    for r in range(8): b((0x0f<<(r%5))&255,(r*37+i)&255,0x33,0x55 if r&1 else 0xaa)
L('map')
for y in range(28):
    for x in range(32):
        t=(x+y)%16 if y<14 else 32+(x*y)%8
        pal=1 if (y//3)&1 else 0; b(t,(pal<<3)|(0x10 if x%7==0 else 0))
L('spry'); b(*[40+12*i for i in range(8)],0xd0)
L('sprx')
for i in range(8): b(60+15*i,33+i%4)
L('sw1')
for i in range(3,10): b((i*5&15)<<4|(15-i),i)
L('sw0')
for i in range(3,10):
    r,g,bl=(i*3)&15,(i*7+2)&15,(15-i)&15
    b(0x0f if i==3 else g<<4|r,0 if i==3 else bl)
L('pal')
for i in range(32):
    r,g,bl=(i*3)&15,(i*7+2)&15,(15-i)&15; 
    if i>15: r=g=bl=i-16                                       # second palette is a grey ramp
    b(g<<4|r,bl)
for f in fix:
    if len(f)==3: c[f[0]:f[0]+2]=lab[f[1]].to_bytes(2,'little')
    else:
        o=lab[f[1]]-f[0]-1; assert -128<=o<128,f; c[f[0]]=o&255
c+=bytes(0x10000-len(c))
open(sys.argv[1],'w').write('\n'.join('%02x'%v for v in c)+'\n')
if len(sys.argv)>2: open(sys.argv[2],'wb').write(c)
