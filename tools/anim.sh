# Records the loading screen in MAME, every second refresh, for tools/screens.py.
set -e
O=$PWD/build/anim; rm -rf "$O"; mkdir -p "$O"; T=$(mktemp -d); F=$PWD/build/host.bin; L=$PWD/sim/md.lua
python3 -c "
import sys; a=open('build/app.md','rb').read()+open('build/test.gg','rb').read(); open('$T/a.md','wb').write(a.ljust(0x200000,b'\\xff'))"
cd $T
ANIM=1 TURBO=1 FRAMES=$F SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy /usr/games/mame genesis -cart $T/a.md -video soft -window -sound none -skip_gameinfo -nothrottle -autoboot_delay 0 -autoboot_script $L -snapshot_directory $T -seconds_to_run 12 -noreadconfig 2>&1 | grep -E "DONE|ERROR" || true
cp $T/a*.png "$O"; ls "$O" | wc -l
