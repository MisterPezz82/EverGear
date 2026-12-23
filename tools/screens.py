"""Pictures for the project page: simulated game pictures inside the bezel as a 4:3 television shows them, and the
loading screen from tools/anim.sh. usage: screens.py out_dir name=picture.bin ...
A picture is sim/game.cpp's dump: five bytes a pixel, the last colour being what the Mega Drive shows."""
import glob,sys
from pathlib import Path
from PIL import Image
out=Path(sys.argv[1]); out.mkdir(parents=True,exist_ok=True)
def tv(im):
    """With the borders a television can show: 13 dots each side, 11 lines above and 8 below, all black."""
    q=Image.new('RGB',(282,243)); q.paste(im,(13,11)); return q.resize((2256,1944),0).resize((1289,972),Image.LANCZOS)
base=Image.open('build/bezel.ppm').convert('RGB')
for a in sys.argv[2:]:
    name,f=a.split('=',1); d=open(f,'rb').read(); hole=Image.new('RGB',(160,144))
    hole.putdata([tuple(((d[i+2]<<8|d[i+3])>>k&15)*255//14 for k in (0,4,8)) for i in range(0,len(d),5)])
    im=base.copy(); im.paste(hole,(48,36)); tv(im).save(out/f'{name}.png')
fr=[Image.open(p).convert('RGB') for p in sorted(glob.glob('build/anim/a*.png'))]
k=next(i for i in range(len(fr)) if max(fr[i].getpixel((44,120)))>30 and i>4)
e=min(k+104,len(fr))
g=[tv(q).resize((645,486),Image.LANCZOS).quantize(256,kmeans=2,dither=0) for q in fr[k:e]]
g[0].save(out/'loading.gif',save_all=True,append_images=g[1:],duration=[34]*(len(g)-1)+[700],loop=0)
tv(fr[k+20]).save(out/'loading-turbo-off.png'); tv(fr[k+60]).save(out/'loading-turbo-on.png')
for n,c in(('auto','options0'),('japan','options1'),('overseas','options2')): tv(Image.open(f'build/md-{c}-start.png').convert('RGB')).save(out/f'options-{n}.png')   # from sim/test_host.py options
print(k,len(fr),len(g))
