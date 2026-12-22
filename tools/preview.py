"""Console screenshot as a 4:3 television shows it: 256-wide pixels are 8:7."""
import sys
from PIL import Image
im=Image.open(sys.argv[1]).convert('RGB'); w,h=im.size
par={256:8/7,320:32/35}[w]
im.resize((w*8,h*8),0).resize((round(w*par*4),h*4),Image.LANCZOS).save(sys.argv[2])
