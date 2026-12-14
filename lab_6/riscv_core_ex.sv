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
  input  logic [REG_WIDTH-1:0]   i_rs1_addr,
  input  logic [REG_WIDTH-1:0]   i_rs2_addr,
  input  logic [XLEN-1:0]        i_pc,
  input  logic                   i_is_jalr,

  input  logic                   i_fw_reg_write,
  input  logic [XLEN-1:0]        i_fw_rd_data,
  input  logic [REG_WIDTH-1:0]   i_fw_rd_addr,

  output logic [XLEN-1:0]        o_alu_result,
  output logic                   o_mem_read,
  output logic                   o_reg_write,
  output logic                   o_mem_write,
  output logic [REG_WIDTH-1:0]   o_rd_addr,
  output logic [XLEN-1:0]        o_store_data,
  output logic [XLEN-1:0]        o_pc_target,
  output logic                   o_pc_transfer
);

  localparam logic [XLEN-1:0] pc_incr = XLEN'(ADDR_INCR);

  logic [XLEN-1:0] alu_result;
  logic [XLEN-1:0] src2;
  logic [XLEN-1:0] fw_rs1_data, fw_rs2_data;
  logic [XLEN-1:0] src_pc;
  logic [XLEN:0] pc_adder_sum;

  //----------------------------------------------------------------------------
  // FORWARDING
  //----------------------------------------------------------------------------
  // fw_rs1_data and fw_rs2_data are the values of rs1 and rs2 that the
  // instruction in EX must use: the newest value of each register, which may
  // still be in the EX/ME or ME/WB register rather than in the register file.
  //--------- COMPLETE FROM HERE ---------
  // For now, the values read from the register file (no forwarding): replace
  // them, then use fw_rs1_data and fw_rs2_data wherever EX needs the value of
  // a register.
  function automatic logic [XLEN-1:0] forward(input logic [REG_WIDTH-1:0] addr,
                                              input logic [XLEN-1:0]      rf_data);
    if (addr != REG_X0 && addr == o_rd_addr && o_reg_write && !o_mem_read)
      return o_alu_result;
    else if (addr != REG_X0 && addr == i_fw_rd_addr && i_fw_reg_write)
      return i_fw_rd_data;
    else
      return rf_data;
  endfunction : forward

  always_comb begin : FORWARDING
    fw_rs1_data = forward(i_rs1_addr, i_rs1_data);
    fw_rs2_data = forward(i_rs2_addr, i_rs2_data);
  end : FORWARDING
  //----------------------------------------------------------------------------
  // ALU
  //----------------------------------------------------------------------------
  assign src2 = (i_alu_src_imm == 1'b1) ? i_imm : fw_rs2_data;

  riscv_alu RISCV_ALU (
      .i_arith,
      .i_sign,
      .i_opcode (i_alu_op),
      .i_shamt  (src2[SHAMT_WIDTH-1:0]),
      .i_src1   (fw_rs1_data),
      .i_src2   (src2),
      .o_res    (alu_result)
    );

  //----------------------------------------------------------------------------
  // BRANCH / JUMP
  //----------------------------------------------------------------------------
  // Target: pc + imm (branch, JAL) or rs1 + imm (JALR)
  assign src_pc = (i_is_jalr == 1'b1) ? fw_rs1_data : i_pc;

  riscv_adder #(.N(XLEN))
    RISCV_PC_ADDER (
      .i_a        (i_imm),
      .i_b        (src_pc),
      .i_sign     (1'b1),
      .i_sub      (1'b0),
      .o_sum      (pc_adder_sum)
    );

  // JALR clears bit 0 of its target; branch and JAL targets are already even
  assign o_pc_target = pc_adder_sum[XLEN-1:0] & JUMP_MASK;

  // Taken jump or branch: also flushes the younger instructions, which were
  // fetched from the wrong path. BEQ is taken when rs1 - rs2 is zero.
  assign o_pc_transfer = i_jump || (i_branch && alu_result == '0);

  //----------------------------------------------------------------------------
  // EX/ME REGISTER
  //----------------------------------------------------------------------------
  always_ff @(posedge i_clk or negedge i_rstn) begin
    if (i_rstn == 1'b0) begin
      o_mem_read <= 1'b0;
      o_reg_write <= 1'b0;
      o_mem_write <= 1'b0;
      o_rd_addr <= '0;
      o_store_data <= '0;
      o_alu_result <= '0;
    end else begin
      if (i_jump == 1'b1) begin
        o_alu_result <= i_pc + pc_incr;           // JAL/JALR link
      end else begin
        o_alu_result <= alu_result;
      end
      o_mem_read <= i_mem_read;
      o_reg_write <= i_reg_write;
      o_mem_write <= i_mem_write;
      o_rd_addr <= i_rd_addr;
      o_store_data <= fw_rs2_data;
    end
  end

endmodule : riscv_core_ex
