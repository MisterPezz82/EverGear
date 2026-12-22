create_clock -name CLK -period 20.000 [get_ports CLK]
derive_pll_clocks
derive_clock_uncertainty
set_false_path -from [get_ports {MD_SRSTFn BTN}]
# Board reset enters pc only through this three-stage synchronizer.
set_false_path -to [get_registers {rst[0]}]
