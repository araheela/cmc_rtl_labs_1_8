`timescale 1ns / 1ps

module riscv_alu
  import riscv_pkg::*;
(
  input  logic                   i_arith,                    // Arith/Logic
  input  logic                   i_sign,                     // Signed/Unsigned
  input  logic [ALUOP_WIDTH-1:0] i_opcode,                   // ALU opcodes
  input  logic [SHAMT_WIDTH-1:0] i_shamt,                    // Shift Amount
  input  logic [XLEN-1:0]        i_src1,                     // Operand A
  input  logic [XLEN-1:0]        i_src2,                     // Operand B
  output logic [XLEN-1:0]        o_res                       // Result
);

  logic [XLEN-1:0] shifter_res;
  logic [XLEN:0]   adder_res;
  logic [XLEN-1:0] slt_res;

  //----------------------------------------------------------------------------
  //  SHIFTER
  //----------------------------------------------------------------------------
  always_comb begin : p_shift
    //--------- COMPLETE FROM HERE ---------
    //shifter_res = '0;  // placeholder, replace

case (i_opcode)
      ALUOP_SR :
        if (i_arith == 1'b1)
          shifter_res = $signed(i_src1) >>> i_shamt;
        else
          shifter_res = i_src1 >> i_shamt;
      default : shifter_res = i_src1 << i_shamt;
    endcase


  end : p_shift

  //----------------------------------------------------------------------------
  // ADDER
  //----------------------------------------------------------------------------
  riscv_adder #(
      .N(XLEN))
    u_adder (
      .i_a    (i_src1),
      .i_b    (i_src2),
      .i_sign (i_sign),
      .i_sub  (i_arith),
      .o_sum  (adder_res));

  assign slt_res[XLEN-1:1] = '0  ;
  assign slt_res[0] =adder_res[XLEN] ; 

  //----------------------------------------------------------------------------
  //  RESULT SELECTION
  //----------------------------------------------------------------------------
  always_comb begin : p_res
    //--------- COMPLETE FROM HERE ---------
   
unique case (i_opcode)

	ALUOP_SR: o_res = shifter_res; 
	ALUOP_SL: o_res = shifter_res;

	ALUOP_SLT: o_res = slt_res ; 
	
	ALUOP_ADD: o_res =  adder_res[XLEN-1:0] ;
        
	ALUOP_XOR: o_res = i_src1 ^ i_src2; 
	ALUOP_OR: o_res = i_src1 | i_src2; 
	ALUOP_AND: o_res = i_src1 & i_src2; 
	//ALUOP_OTHER: o_res = i_src2; 

        default: o_res = i_src2;     // placeholder, replace

endcase



  end : p_res

endmodule : riscv_alu






