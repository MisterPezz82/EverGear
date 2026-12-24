# Fast local copy: builds on the Windows mount are slow.
set -eu
src=$PWD; d=$(mktemp -d /tmp/gear.XXXXXX); cp -r rtl sim tools "$d"; cd "$d"
sed -i "s#--exe ../sim/run.cpp#--exe $d/sim/run.cpp#" tools/sim.sh
rc=0; bash tools/sim.sh "$@" >log 2>&1 || rc=$?
grep -iE 'error|console clock|did not|store:|RESULT' log | tail -40
mkdir -p "$src/build"; cp log "$src/build/sim.log"; cp build/frame.txt build/test.gg build/host.bin build/fade.bin build/swap.bin "$src/build/" 2>/dev/null || true
exit $rc
