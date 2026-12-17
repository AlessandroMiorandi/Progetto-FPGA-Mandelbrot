create_clock -name CLOCK_50 \
    -period 20.000 \
    -waveform {0.000 10.000} \
    [get_ports {CLOCK_50}]
	 
create_generated_clock -name clk_100 \
    -source [get_ports {CLOCK_50}] \
    -multiply_by 2 \
    [get_pins {pll_inst|altpll_component|auto_generated|pll1|clk[0]}]
	 