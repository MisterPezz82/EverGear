set -eu
mkdir -p build
python3 tools/bezel.py host/bezel.h build/bezel.ppm
python3 tools/splash.py host/font.h host/splash.h
m68k-linux-gnu-gcc -m68000 -O2 -ffreestanding -fno-pic -fno-pie -fno-builtin -fomit-frame-pointer -nostdlib -no-pie -Wl,--build-id=none -Wl,-T,host/se.ld host/start.S host/main.c -o build/launcher.elf
m68k-linux-gnu-objcopy -O binary build/launcher.elf build/launcher.bin
python3 - <<'END'
from pathlib import Path
b=bytearray(Path('build/launcher.bin').read_bytes())
assert b[0x100:0x104]==b'SEGA' and b[0x1f0:0x1f3]==b'JUE' and b[0x1b0:0x1bc]==b' '*12
assert len(b)<32768 and b[-2:]==bytes(2)
b[-2:]=((-sum(b[1024::2])*256-sum(b[1025::2]))&65535).to_bytes(2,'big')
b.extend(bytes(32768-len(b)))
b[0x1a4:0x1a8]=(32767).to_bytes(4,'big')
b[0x18e:0x190]=((sum(b[512::2])*256+sum(b[513::2]))&65535).to_bytes(2,'big')
Path('build/app.md').write_bytes(b)
END
