#!/usr/bin/env python3
"""Best Mega Drive colour for each of the 4,096 Game Gear colours, by Oklab distance (CIE Lab turned dark blues purple).
The console's eight output levels are uneven (0,52,87,116,144,172,206,255), so matching red,
green and blue separately shifts hues. Greys are kept neutral."""
MD=(0,52,87,116,144,172,206,255)
def lab(c):                                   # Oklab, hue and strength weighted 2.5 to 1 over lightness
    r,g,b=[(v/255/12.92 if v/255<=.04045 else ((v/255+.055)/1.055)**2.4) for v in c]
    l=(.4122214708*r+.5363325363*g+.0514459929*b)**(1/3); m=(.2119034982*r+.6806995451*g+.1073969566*b)**(1/3)
    s=(.0883024619*r+.2817188376*g+.6299787005*b)**(1/3)
    L=.2104542553*l+.7936177850*m-.0040720468*s; x=1.206/1.03*L-.206
    t=(x+(x*x+.12*1.206/1.03*L)**.5)/2          # Oklab's lightness "toe": near-black stays near black
    k=2.5*t/L if L else 0
    return t,k*(1.9779984951*l-2.4285922050*m+.4505937099*s),k*(.0259040371*l+.7827717662*m-.8086757660*s)
ALL=[(b<<6|g<<3|r,lab((MD[r],MD[g],MD[b])),r==g==b) for b in range(8) for g in range(8) for r in range(8)]
T=[]
for v in range(4096):                         # 0BGR, four bits each
    b,g,r=v>>8,v>>4&15,v&15; l=lab((r*17,g*17,b*17)); grey=r==g==b
    T.append(min((sum((p-q)**2 for p,q in zip(l,m)),k) for k,m,n in ALL if n or not grey)[1])
greys=[T[v*0x111]&7 for v in range(16)]; assert greys==sorted(greys); print('greys',greys)
with open('rtl/gg_match.sv','w',newline='\n') as f:
    f.write('// Made by tools/match.py: closest console colour for each handheld colour, both BGR.\n'
            'module gg_match(input clk,input [11:0] a,output reg [8:0] q);\n    (* romstyle="M9K" *) reg [8:0] rom[0:4095];\n    initial begin\n')
    for i in range(0,4096,8): f.write('        '+' '.join(f"rom[{i+j}]=9'h{T[i+j]:03x};" for j in range(8))+'\n')
    f.write('    end\n    always @(posedge clk) q<=rom[a];\nendmodule\n')
with open('sim/match.h','w',newline='\n') as f: f.write('static const short match[4096]={'+','.join(map(str,T))+'};\nstatic int md(int c){int m=match[c];return (m>>6)<<9|(m>>3&7)<<5|(m&7)<<1;}\n')
