# Timing constraints of the core

# Clock. The period is the Tcl variable PERIOD (in ns), set by synth.tcl, so
# that the same constraints serve every period.
create_clock -name clk -period $PERIOD [get_ports i_clk]

# Both memories are synchronous RAMs on the same clock as the core. Their
# read data is valid 0.5 ns after the rising edge (access time). They sample
# their address, enable and write data on the rising edge, with a setup time
# of 0.2 ns.
# The asynchronous reset has no timing relation with the clock here.
set ram_data [get_ports {i_imem_read* i_dmem_read*}]
set_input_delay  -clock clk 0.5 $ram_data
set_output_delay -clock clk 0.2 [all_outputs]

# Electrical environment: what drives the inputs and what the outputs drive
set_driving_cell -lib_cell BUFX2 $ram_data
set_load 0.01 [all_outputs]
