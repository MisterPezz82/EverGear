-- 16 KiB video RAM. Port A: CPU read/write. Port B: display read.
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
