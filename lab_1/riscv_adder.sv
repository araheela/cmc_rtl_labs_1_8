`timescale 1ns / 1ps

module riscv_adder #(
  parameter int N = 32
) (
  input  logic [N-1:0] i_a,
  input  logic [N-1:0] i_b,
  input  logic         i_sign,
  input  logic         i_sub,
  output logic [N:0]   o_sum
);
logic  [N:0] i_a_ext, i_b_ext;
//--------------------------------------
//--------- COMPLETE FROM HERE ---------
always_comb
begin


i_a_ext = i_sign ? {i_a[N-1],i_a}  : {1'b0,i_a}  ;
i_b_ext = i_sign ? {i_b[N-1],i_b}  : {1'b0,i_b}  ;
 
end



assign o_sum = i_sub ? (i_a_ext - i_b_ext) : (i_a_ext + i_b_ext);





endmodule : riscv_adder
