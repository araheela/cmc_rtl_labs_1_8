`timescale 1ns / 1ps

module riscv_core_id
  import riscv_pkg::*;
(
  input  logic                   i_clk,
  input  logic                   i_rstn,

  input  logic                   i_flush,
  input  logic [XLEN-1:0]        i_instr,
  input  logic                   i_reg_write,
  input  logic [REG_WIDTH-1:0]   i_rd_addr,
  input  logic [XLEN-1:0]        i_rd_data,
  input  logic [XLEN-1:0]        i_pc,

  output logic                   o_branch,
  output logic                   o_jump,
  output logic                   o_mem_read,
  output logic                   o_reg_write,
  output logic                   o_mem_write,
  output logic [REG_WIDTH-1:0]   o_rd_addr,
  output logic                   o_arith,
  output logic                   o_sign,
  output logic [XLEN-1:0]        o_imm,
  output logic                   o_alu_src_imm,
  output logic [ALUOP_WIDTH-1:0] o_alu_op,
  output logic [XLEN-1:0]        o_rs1_data,
  output logic [XLEN-1:0]        o_rs2_data,
  output logic [REG_WIDTH-1:0]   o_rs1_addr,
  output logic [REG_WIDTH-1:0]   o_rs2_addr,
  output logic [XLEN-1:0]        o_pc,
  output logic                   o_is_jalr,
  output logic                   o_stall
);

  logic [OPCODE_WIDTH-1:0] opcode;
  logic [2:0] funct3;
  logic [6:0] funct7;
  logic [REG_WIDTH-1:0] rs1, rs2, rd;
  logic [XLEN-1:0] i_imm, s_imm, b_imm, u_imm, j_imm;
  logic bubble;

  riscv_rf RISCV_RF (
      .i_clk,
      .i_rstn,
      .i_we(i_reg_write),
      .i_addr_ra(rs1),
      .i_addr_rb(rs2),
      .i_addr_w(i_rd_addr),
      .i_data_w(i_rd_data),
      .o_data_ra(o_rs1_data),
      .o_data_rb(o_rs2_data)
    );

  //----------------------------------------------------------------------------
  // INSTRUCTION FIELDS
  //----------------------------------------------------------------------------
  assign opcode = i_instr[6:0];
  assign funct3 = i_instr[14:12];
  assign funct7 = i_instr[31:25];
  assign rs1    = i_instr[19:15];
  assign rs2    = i_instr[24:20];
  assign rd     = i_instr[11:7];

  // Immediates, sign-extended from instr[31]
  assign i_imm = {{21{i_instr[31]}}, i_instr[30:20]};
  assign s_imm = {{21{i_instr[31]}}, i_instr[30:25], i_instr[11:7]};
  assign b_imm = {{20{i_instr[31]}}, i_instr[7], i_instr[30:25], i_instr[11:8], 1'b0};
  assign u_imm = {i_instr[31:12], 12'b0};
  assign j_imm = {{12{i_instr[31]}}, i_instr[19:12], i_instr[20], i_instr[30:21], 1'b0};

  //----------------------------------------------------------------------------
  // HAZARD DETECTION
  //----------------------------------------------------------------------------
  // o_stall: 1 when the instruction in ID must wait one cycle in ID (load-use
  // hazard). bubble: 1 when the instruction in ID must leave ID as a bubble,
  // an instruction with no effect.
  //--------- COMPLETE FROM HERE ---------
  //assign o_stall = 1'b0;
assign o_stall = o_mem_read && o_rd_addr != REG_X0 &&
                   (rs1 == o_rd_addr || rs2 == o_rd_addr);
  assign bubble  = i_flush || o_stall;

  //----------------------------------------------------------------------------
  // DECODE
  //----------------------------------------------------------------------------
  always_ff @(posedge i_clk or negedge i_rstn) begin
    if (i_rstn == 1'b0) begin
      o_pc <= '0;
      o_rd_addr <= '0;
      o_rs1_addr <= '0;
      o_rs2_addr <= '0;
      o_reg_write <= 1'b0;
      o_mem_read <= 1'b0;
      o_mem_write <= 1'b0;
      o_branch <= 1'b0;
      o_jump <= 1'b0;
      o_is_jalr <= 1'b0;
      o_alu_op <= ALUOP_ADD;
      o_arith <= 1'b0;
      o_sign <= 1'b0;
      o_alu_src_imm <= 1'b0;
      o_imm <= '0;
    end else begin
      o_pc <= i_pc;
      o_rd_addr <= rd;
      o_rs1_addr <= rs1;
      o_rs2_addr <= rs2;

      // Defaults: no side effect (a bubble), ALU computes rs1 + rs2
      o_reg_write <= 1'b0;
      o_mem_read <= 1'b0;
      o_mem_write <= 1'b0;
      o_branch <= 1'b0;
      o_jump <= 1'b0;
      o_is_jalr <= 1'b0;
      o_alu_op <= ALUOP_ADD;
      o_arith <= 1'b0;
      o_sign <= 1'b0;
      o_alu_src_imm <= 1'b0;
      o_imm <= '0;

      if (bubble == 1'b0) begin
        case (opcode)
          OPCODE_LUI : begin                          // rd = imm
            o_reg_write <= 1'b1;
            o_alu_op <= ALUOP_OTHER;
            o_alu_src_imm <= 1'b1;
            o_imm <= u_imm;
          end
          OPCODE_JAL : begin                          // rd = pc + 4; pc += imm
            o_reg_write <= 1'b1;
            o_jump <= 1'b1;
            o_imm <= j_imm;
          end
          OPCODE_JALR : begin                         // rd = pc + 4; pc = rs1 + imm
            o_reg_write <= 1'b1;
            o_jump <= 1'b1;
            o_is_jalr <= 1'b1;
            o_imm <= i_imm;
          end
          OPCODE_BRANCH : begin                       // BEQ: if (rs1 == rs2) pc += imm
            o_branch <= 1'b1;
            o_arith <= 1'b1;                          // ALU computes rs1 - rs2
            o_imm <= b_imm;
          end
          OPCODE_LOAD : begin                         // LW: rd = mem[rs1 + imm]
            o_reg_write <= 1'b1;
            o_mem_read <= 1'b1;
            o_alu_src_imm <= 1'b1;
            o_imm <= i_imm;
          end
          OPCODE_STORE : begin                        // SW: mem[rs1 + imm] = rs2
            o_mem_write <= 1'b1;
            o_alu_src_imm <= 1'b1;
            o_imm <= s_imm;
          end
          OPCODE_OP_IMM, OPCODE_OP : begin            // rd = rs1 op (imm or rs2)
            o_reg_write <= 1'b1;
            o_alu_src_imm <= (opcode == OPCODE_OP_IMM);
            o_imm <= i_imm;
            case (funct3)
              3'b000 : begin                          // ADD[I], SUB
                o_alu_op <= ALUOP_ADD;
                o_arith <= (opcode == OPCODE_OP) && funct7[5];
              end
              3'b001 : o_alu_op <= ALUOP_SL;          // SLL[I]
              3'b010 : begin                          // SLT[I]
                o_alu_op <= ALUOP_SLT;
                o_arith <= 1'b1;
                o_sign <= 1'b1;
              end
              3'b011 : begin                          // SLT[I]U
                o_alu_op <= ALUOP_SLT;
                o_arith <= 1'b1;
              end
              3'b100 : o_alu_op <= ALUOP_XOR;         // XOR[I]
              3'b101 : begin                          // SRL[I], SRA[I]
                o_alu_op <= ALUOP_SR;
                o_arith <= funct7[5];
              end
              3'b110 : o_alu_op <= ALUOP_OR;          // OR[I]
              3'b111 : o_alu_op <= ALUOP_AND;         // AND[I]
              default : ;
            endcase
          end
          default : ;                                 // Unsupported: bubble
        endcase
      end
    end
  end

endmodule : riscv_core_id
