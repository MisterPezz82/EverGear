set -eu
mkdir -p build/sim; cd build/sim
cp ../../rtl/core/*.vhd .; C=.
# GHDL wants literal case choices here. Same encoding, simulation copy only.
python3 - <<'P'
import re
n=dict(WAITING='000',COMPARE='001',LOAD_N='010',LOAD_X='011',LOAD_0='100',LOAD_1='101',LOAD_2='110',LOAD_3='111')
s=open('vdp_sprites.vhd').read()
s=re.sub(r"when '([01])' & (\w+)",lambda m:'when "'+m[1]+n[m[2]]+'"',s)
s=s.replace('case smode_M4 & state is','case sel is').replace('with smode_M4 & state select','sel <= smode_M4 & state;\n\twith sel select')
s=s.replace('\tsignal count:','\tsignal sel: std_logic_vector(3 downto 0);\n\tsignal count:',1)
open('vdp_sprites.vhd','w').write(s)
s=open('T80.vhd').read()
assert s.count('ioq and x"7"')==1
open('T80.vhd','w').write(s.replace('ioq and x"7"','ioq and "000000111"').replace('alu : entity','alu_unit : entity').replace('Regs : entity','reg_unit : entity').replace('mcode : entity','mc_unit : entity'))
P
ghdl -a --std=08 -fsynopsys -frelaxed $C/T80_ALU.vhd $C/T80_MCode.vhd $C/T80_Reg.vhd $C/T80.vhd $C/T80s.vhd $C/vram16.vhd $C/vdp_cram.vhd $C/vdp_background.vhd $C/vdp_sprite_shifter.vhd $C/vdp_sprites.vhd $C/vdp_main.vhd $C/vdp.vhd $C/video.vhd
# The settings gg_machine.sv gives the CPU. The instance below loses them, so they must be set here.
ghdl --synth --std=08 -fsynopsys -frelaxed -gMode=0 -gT2Write=0 -gIOWait=1 --out=verilog --no-formal T80s >T80s.v
ghdl --synth --std=08 -fsynopsys -frelaxed --out=verilog --no-formal vdp >vdp.v
ghdl --synth --std=08 -fsynopsys -frelaxed --out=verilog --no-formal video >video.v
# Escape names that are SystemVerilog keywords.
sed -i -E 's/\bdo\b/do_o/g; s/\bpriority\b/prio/g; s/u0_\\reg /u0_regs /g' T80s.v vdp.v
cd ../..
python3 sim/testrom.py build/rom.hex build/test.gg
mkdir -p build/fade; python3 sim/testrom.py build/fade/rom.hex build/fade.gg fade
mkdir -p build/swap; python3 sim/testrom.py build/swap/rom.hex build/swap.gg swap
sed 's/#(\.[^;]*)) cpu(/cpu(/; s/vdp #(\.MAX_SPPL(7)) graphics/vdp graphics/' rtl/gg_machine.sv >build/sim/gg_machine.sv
verilator -cc -O2 -j 8 -Wno-fatal -Wno-lint --top-module tb build/sim/gg_machine.sv rtl/gg_mapper.sv rtl/gg_sync.sv rtl/gg_rom.sv rtl/gg_frame.sv rtl/gg_match.sv rtl/core/jt89*.v build/sim/T80s.v build/sim/vdp.v build/sim/video.v sim/tb.sv --exe ../sim/run.cpp --Mdir build/obj --build
verilator -cc -O2 -Wno-fatal -Wno-lint --top-module gg_frame rtl/gg_frame.sv rtl/gg_match.sv --exe "$PWD/sim/frame.cpp" --Mdir build/objf --build
cd build
# Console clocks up to 200 ppm either way, and a first sync that's 5 lines out.
pids=; ./objf/Vgg_frame & pids="$pids $!"
for o in "0 0" "-200 0" "200 0" "0 5" "100 30"; do d=r${o// /_}; mkdir -p $d; cp rom.hex $d; (cd $d; ../obj/Vtb "${1:-30}" host.bin $o) & pids="$pids $!"; done
(cd fade; ../obj/Vtb 150 host.bin 0 0 140) & pids="$pids $!"
(cd swap; ../obj/Vtb 150 host.bin 0 0 140) & pids="$pids $!"
rc=0; for p in $pids; do wait $p || rc=1; done; cp r0_0/frame.txt r0_0/host.bin .; cp fade/host.bin fade.bin; cp swap/host.bin swap.bin; echo "RESULT frame checks rc $rc"; exit $rc
