# Timing constraints of the EX stage

# Clock: 3 ns, i.e. 333 MHz
create_clock -name clk -period 2.2 [get_ports i_clk]

# The inputs come from the ID/EX register: they change 0.3 ns after the clock.
# The asynchronous reset has no timing relation with the clock here.
set data_inputs [remove_from_collection [all_inputs] [get_ports {i_clk i_rstn}]]
set_input_delay -clock clk 0.3 $data_inputs

# The registered outputs go to the ME stage. The PC target and transfer are
# used in the same cycle by the IF stage, which needs them 1 ns before the edge.
set_output_delay -clock clk 0.3 [all_outputs]
set_output_delay -clock clk 1.0 [get_ports o_pc_*]

# Electrical environment: what drives the inputs and what the outputs drive
set_driving_cell -lib_cell BUFX2 $data_inputs
set_load 0.01 [all_outputs]
