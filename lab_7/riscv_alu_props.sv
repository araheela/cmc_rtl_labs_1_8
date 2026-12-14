`timescale 1ns / 1ps

// Properties of the ALU (Section 4), attached to it by the bind statement at
// the end of the file. The ALU has no clock: the properties are immediate
// assertions, checked every time an input changes.
module riscv_alu_props
  import riscv_pkg::*;
(
  input logic                   i_arith,
  input logic                   i_sign,
  input logic [ALUOP_WIDTH-1:0] i_opcode,
  input logic [SHAMT_WIDTH-1:0] i_shamt,
  input logic [XLEN-1:0]        i_src1,
  input logic [XLEN-1:0]        i_src2,
  input logic [XLEN-1:0]        o_res
);

  // Reference model of lab 4: the operations computed on 64-bit integers,
  // where they cannot overflow
  function automatic logic [XLEN-1:0] alu_model(input logic [ALUOP_WIDTH-1:0] opcode,
                                                input logic arith, input logic sign,
                                                input logic [SHAMT_WIDTH-1:0] shamt,
                                                input logic [XLEN-1:0] src1,
                                                input logic [XLEN-1:0] src2);
    longint u1, u2;   // Unsigned values of the operands
    longint s1, s2;   // Signed values of the operands
    longint a, b;     // Operands of ADD and SLT, selected by i_sign
    longint res;
    u1 = longint'(src1);
    u2 = longint'(src2);
    s1 = longint'($signed(src1));
    s2 = longint'($signed(src2));
    a  = (sign == 1'b1) ? s1 : u1;
    b  = (sign == 1'b1) ? s2 : u2;
    case (opcode)
      ALUOP_ADD : res = (arith == 1'b1) ? a - b : a + b;
      ALUOP_SLT : res = (a < b) ? 1 : 0;
      ALUOP_SL  : res = u1 << shamt;
      ALUOP_SR  : res = (arith == 1'b1) ? s1 >>> shamt : u1 >> shamt;
      ALUOP_XOR : res = u1 ^ u2;
      ALUOP_OR  : res = u1 | u2;
      ALUOP_AND : res = u1 & u2;
      default   : res = u2;
    endcase
    return res[XLEN-1:0];
  endfunction

  logic [XLEN-1:0] expected;                     // Result of the reference model
  assign expected = alu_model(i_opcode, i_arith, i_sign, i_shamt, i_src1, i_src2);

  always_comb begin : p_props
    // SLT is only specified with i_arith = 1: the ID stage always sets it for
    // SLT[I] and SLT[I]U, since the comparison is a subtraction
    //if (i_opcode == ALUOP_SLT)
    //  m_slt_sub : assume (i_arith == 1'b1);
m_slt_sub : assume (i_opcode != ALUOP_SLT || i_arith ==1'b1);
    // The ALU computes what the reference model computes, for every input
    a_alu : assert (o_res == expected);
  end : p_props

endmodule : riscv_alu_props

bind riscv_alu riscv_alu_props u_props (.*);
