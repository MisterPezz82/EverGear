#!/usr/bin/env python3
"""Copy the parts of SMS_MiSTer we use into rtl/core, with small checked edits.
The vendor tree is never modified. Every edit must match exactly once."""
import re
from pathlib import Path
root=Path(__file__).resolve().parent.parent
src=root/'vendor/SMS_MiSTer/rtl'; out=root/'rtl/core'; out.mkdir(parents=True,exist_ok=True)
def get(n): return (src/n).read_text(encoding='utf-8',errors='replace').replace('\r\n','\n')
def edit(t,pairs):
    for a,b in pairs:
        assert t.count(a)==1,(t.count(a),a)
        t=t.replace(a,b)
    return t
for n in ('vdp_main.vhd','vdp_background.vhd','vdp_sprites.vhd','vdp_sprite_shifter.vhd','video.vhd',
          'T80/T80_ALU.vhd','T80/T80_MCode.vhd','T80/T80_Reg.vhd','T80/T80.vhd','T80/T80s.vhd',
          'jt89/jt89.v','jt89/jt89_mixer.v','jt89/jt89_noise.v','jt89/jt89_tone.v','jt89/jt89_vol.v'):
    # Plain VHDL-93 direct instantiation, so GHDL accepts it too.
    (out/Path(n).name).write_text(re.sub(r': work\.T80',': entity work.T80',get(n)),encoding='utf-8',newline='\n')
v=get('vdp.vhd')
v=edit(v,[
 # Expose the palette index of each pixel and the CRAM write port.
 ("\t\tcolor:\t\t\tout STD_LOGIC_VECTOR (11 downto 0);\n",
  "\t\tcolor:\t\t\tout STD_LOGIC_VECTOR (11 downto 0);\n\t\tpixel_index:\tout STD_LOGIC_VECTOR (4 downto 0);\n"
  "\t\tcram_wr:\t\tout STD_LOGIC;\n\t\tcram_wr_a:\t\tout STD_LOGIC_VECTOR (4 downto 0);\n\t\tcram_wr_d:\t\tout STD_LOGIC_VECTOR (11 downto 0);\n"),
 ("\tmask_column <= mask_column0;\n",
  "\tmask_column <= mask_column0;\n\tpixel_index <= cram_vdp_A;\n\tcram_wr <= cram_cpu_WE;\n\tcram_wr_a <= cram_vdp_A_in;\n\tcram_wr_d <= cram_vdp_D_in;\n"),
])
# 16 KiB video RAM instead of the 32 KiB System E arrangement.
a=v.index("\tvdp_vram_inst : entity work.dpram"); b=v.index("  -- Route port-A read data")
v=v[:a]+"""\tvdp_vram_inst : entity work.vram16
    port map (
      clk => clk_sys,
      address_a => vram_portA_address(13 downto 0), wren_a => vram_portA_wren,
      data_a => vram_portA_data, q_a => vram_cpu_D_out_raw,
      address_b => vram_vdp_A, q_b => vram_vdp_D);

"""+v[b:]
# No save-state access to CRAM, so it can live in block RAM.
v=edit(v,[("\t\tss_D             => ss_cram_out,\n\t\tss_wr            => ss_cram_wr,\n\t\tss_A             => ss_cram_A,\n\t\tss_wD            => ss_cram_D\n","@@"),
          ("\t\tvdp_D\t\t\t\t=> cram_vdp_D,\n@@","\t\tvdp_D\t\t\t\t=> cram_vdp_D\n"),
          ("\t-- Save-state: VDP register snapshot (combinational)\n","\t-- Save-state: VDP register snapshot (combinational)\n"),
          ("\tmask_column <= mask_column0;\n","\tss_cram_out <= (others => '0');\n\tmask_column <= mask_column0;\n")])
(out/'vdp.vhd').write_text(v,encoding='utf-8',newline='\n')
c=get('vdp_cram.vhd')
a=c.index("\t\t-- Save-state snapshot"); b=c.index("\t);\nend vdp_cram;")
c=c[:a].rstrip().rstrip(';')+"\n"+c[b:]
a=c.index("\t\t\tif ss_wr = '1'"); b=c.index("cpu_WE='1' then"); c=c[:a]+"\t\t\tif "+c[b:]
a=c.index("\t-- Snapshot"); b=c.index("\tprocess (vdp_clk)"); c=c[:a]+c[b:]
(out/'vdp_cram.vhd').write_text(c,encoding='utf-8',newline='\n')
(out/'vram16.vhd').write_text("""-- 16 KiB video RAM. Port A: CPU read/write. Port B: display read.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity vram16 is port(
  clk: in std_logic;
  address_a: in std_logic_vector(13 downto 0); wren_a: in std_logic;
  data_a: in std_logic_vector(7 downto 0); q_a: out std_logic_vector(7 downto 0);
  address_b: in std_logic_vector(13 downto 0); q_b: out std_logic_vector(7 downto 0));
end;
architecture rtl of vram16 is
  type t is array(0 to 16383) of std_logic_vector(7 downto 0);
  signal mem: t;
begin
  process(clk) begin
    if rising_edge(clk) then
      if wren_a='1' then mem(to_integer(unsigned(address_a)))<=data_a; end if;
      q_a<=mem(to_integer(unsigned(address_a)));
      q_b<=mem(to_integer(unsigned(address_b)));
    end if;
  end process;
end;
""",newline='\n')
print('imported',len(list(out.iterdir())),'files')
