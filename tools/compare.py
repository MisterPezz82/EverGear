"""Original Game Gear colours beside the Mega Drive's, from sim/game.cpp frame files.
usage: compare.py out.png title file.bin title file.bin ...   Pixels are drawn 8:7 as on a television."""
import sys
from PIL import Image,ImageDraw,ImageFont
MD=(0,52,87,116,144,172,206,255)            # console output levels, as MAME models them
def load(p):
    d=open(p,'rb').read(); a=Image.new('RGB',(160,144)); b=a.copy(); c=a.copy(); bad=0; pa,pb,pc=a.load(),b.load(),c.load()
    for i in range(23040):
        o=d[i*5]<<8|d[i*5+1]; m=d[i*5+2]<<8|d[i*5+3]; x,y=i%160,i//160
        r,g,bl=o>>8,o>>4&15,o&15                # stored red, green, blue as the core orders them
        pa[x,y]=ORDER(r*17,g*17,bl*17); pb[x,y]=ORDER(MD[m>>9&7],MD[m>>5&7],MD[m>>1&7])
        t=TABLE[o]
        if m!=(t>>6)<<9|(t>>3&7)<<5|(t&7)<<1: bad+=1; pc[x,y]=(255,0,255)
    return a,b,c,bad
TABLE=[int(v) for v in open('sim/match.h').read().split('{')[1].split('}')[0].split(',')]
ORDER=lambda hi,mid,lo:(lo,mid,hi)          # 0BGR on both machines
if __name__=='__main__':
    out,args=sys.argv[1],sys.argv[2:]; rows=list(zip(args[::2],args[1::2])); s=3; w,h=round(160*s*8/7),144*s
    f=ImageFont.load_default(20); im=Image.new('RGB',(w*2+30,(h+36)*len(rows)+34),(24,24,24)); dr=ImageDraw.Draw(im)
    dr.text((10,6),'Original Game Gear',fill='white',font=f); dr.text((w+20,6),'On the Mega Drive',fill='white',font=f)
    for k,(t,p) in enumerate(rows):
        a,b,c,bad=load(p); y=34+k*(h+36)
        for j,z in enumerate((a,b)): im.paste(z.resize((160*8,144*8),0).resize((w,h),Image.LANCZOS),(10+j*(w+10),y))
        dr.text((10,y+h+4),f'{t}: {100-bad/230.4:.1f}% of pixels the closest colour available',fill=(200,200,200),font=f); print(t,bad)
    im.save(out)
