`timescale 1ns / 1ps
module riscv_core_ex
  import riscv_pkg::*;
(
  input  logic                   i_clk,
  input  logic                   i_rstn,

  input  logic                   i_branch,
  input  logic                   i_jump,
  input  logic                   i_mem_read,
  input  logic                   i_reg_write,
  input  logic                   i_mem_write,
  input  logic [REG_WIDTH-1:0]   i_rd_addr,
  input  logic                   i_arith,
  input  logic                   i_sign,
  input  logic [XLEN-1:0]        i_imm,
  input  logic                   i_alu_src_imm,
  input  logic [ALUOP_WIDTH-1:0] i_alu_op,
  input  logic [XLEN-1:0]        i_rs1_data,
  input  logic [XLEN-1:0]        i_rs2_data,
  input  logic [XLEN-1:0]        i_pc,
  input  logic                   i_is_jalr,

  output logic [XLEN-1:0]        o_alu_result,
  output logic                   o_mem_read,
  output logic                   o_reg_write,
  output logic                   o_mem_write,
  output logic [REG_WIDTH-1:0]   o_rd_addr,
  output logic [XLEN-1:0]        o_store_data,
  output logic [XLEN-1:0]        o_pc_target,
  output logic                   o_pc_transfer
);

  logic [XLEN-1:0] src2, alu_result, link_or_result;


  //----------------------------------------------------------------------------
  // ALU
  //----------------------------------------------------------------------------
  //--------- COMPLETE FROM HERE ---------

assign src2 = i_alu_src_imm ? i_imm : i_rs2_data;

  riscv_alu u_alu (
      .i_arith  (i_arith),
      .i_sign   (i_sign),
      .i_opcode (i_alu_op),
      .i_shamt  (src2[SHAMT_WIDTH-1:0]),
      .i_src1   (i_rs1_data),
      .i_src2   (src2),
      .o_res    (alu_result));



  //----------------------------------------------------------------------------
  // BRANCH / JUMP
  //----------------------------------------------------------------------------
  //--------- COMPLETE FROM HERE ---------

 assign o_pc_target   = ((i_is_jalr ? i_rs1_data : i_pc) + i_imm) & JUMP_MASK;
  assign o_pc_transfer = i_jump | (i_branch & (i_rs1_data == i_rs2_data));




  //----------------------------------------------------------------------------
  // EX/ME REGISTER
  //----------------------------------------------------------------------------
  //--------- COMPLETE FROM HERE ---------
assign link_or_result = i_jump ? i_pc + ADDR_INCR : alu_result;

  always_ff @(posedge i_clk or negedge i_rstn) begin : p_ex_me
    if (!i_rstn) begin
      o_alu_result <= '0;
      o_store_data <= '0;
      o_rd_addr    <= '0;
      o_mem_read   <= 1'b0;
      o_mem_write  <= 1'b0;
      o_reg_write  <= 1'b0;
    end else begin
      o_alu_result <= link_or_result;
      o_store_data <= i_rs2_data;
      o_rd_addr    <= i_rd_addr;
      o_mem_read   <= i_mem_read;
      o_mem_write  <= i_mem_write;
      o_reg_write  <= i_reg_write;
    end
  end : p_ex_me





endmodule : riscv_core_ex
