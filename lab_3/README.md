# Lab 3 — Verification Fundamentals
Part of the CMC course "RTL, Synthesis & Verification" (Mini-RISC-V).
Only my own testbenches are here (XLEN = 4, self-checking).
- riscv_adder_tb.sv: reference model, all 1024 input combinations
- riscv_alu_tb.sv: reference model, all 30720 specified combinations
- riscv_rf_tb.sv: 13 test vectors
- riscv_counter_tb.sv: testbench for the black-box counter
  
## Bugs found
- Buggy adder: unsigned mode sign-extends i_b (256 errors).
- ALU with the buggy adder: unsigned SLT fails (512 errors).


## Results (Cadence Xcelium, xrun)
- adder: TEST PASSED: 1024 cases checked
- adder_buggy: TEST FAILED: 256 error
- alu: TEST PASSED: 30720 cases checked
- alu_buggy: TEST FAILED: 512 errors
- rf: TEST PASSED: 13 vectors
- counter: TEST FAILED: 2 errors
All lines: results/summary.txt
![Counter waveform](results/counter_wave.png)
