"""frame.txt to PNG using ideal Mega Drive levels, 4x nearest neighbour."""
import sys
from PIL import Image
l=open(sys.argv[1]).read().split('\n'); pal=[int(v) for v in l[0].split()]
rgb=[tuple(((p>>s)&7)*255//7 for s in (1,5,9)) for p in pal]
im=Image.new('RGB',(160,144)); im.putdata([rgb[int(v)] for v in l[1].split()])
im.resize((640,576),0).save(sys.argv[2])
