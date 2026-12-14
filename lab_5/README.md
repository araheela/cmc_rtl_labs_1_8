## Results
Simulated with Cadence Xcelium (xrun). 

- rtl: TEST PASSED : 2000 transactions checked (results/rtl.log)
- netlist: TEST PASSED : 2000 transactions checked (results/netlist.log)
- netlist_sdf: TEST PASSED : 2000 transactions checked (results/netlist_sdf.log)
- delay: (results/delay.log)
- sdf_2p2:TEST PASSED : 2000 transactions checked (results/sdf_2p2.log)
- sdf_2p1: TEST FAILED : 27 error(s) in 2000 transactions (results/sdf_2p1.log)
- Synthesis (Genus, gsclib045,2.2ns clock):
- critical path (results/sdf_2p1.log)
![carry glitches](w1.png)
![carry glitches](w2.png)
