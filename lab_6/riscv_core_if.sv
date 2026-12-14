`timescale 1ns / 1ps

module riscv_core_if
  import riscv_pkg::*;
(
  input  logic            i_clk,
  input  logic            i_rstn,

  output logic            o_imem_en,
  output logic [10:0]     o_imem_addr,
  input  logic [31:0]     i_imem_read,

  input  logic            i_flush,
  input  logic            i_stall,
  input  logic [XLEN-1:0] i_pc_target,
  input  logic            i_pc_transfer,
  output logic [XLEN-1:0] o_instr,
  output logic [XLEN-1:0] o_pc
);

  // The memory is addressed with the next PC, so its registered read address
  // loads on the same edge as the PC and i_imem_read is the instruction at pc
  // during the whole cycle. After reset both are 0.
  logic [XLEN-1:0] pc, next_pc;

  assign o_imem_addr = next_pc[10:0];
  // Always enabled: during a stall the next PC is the current one, so the
  // memory re-reads the same address
  assign o_imem_en = 1'b1;

  // COMPLETE: the PC must not advance during a stall (i_stall of riscv_pc)
  riscv_pc RISCV_PC
        (.i_clk, .i_rstn, .i_stall(i_stall), .i_transfer(i_pc_transfer), .i_target(i_pc_target), .o_pc(pc), .o_next_pc(next_pc));

  // IF/ID register
  always_ff @(posedge i_clk or negedge i_rstn) begin
    if (i_rstn == 1'b0) begin
      o_instr <= '0;
      o_pc <= '0;
    end else begin
      //--------- COMPLETE FROM HERE ---------
      // Flush and stall
if (i_flush == 1'b1) begin
o_instr <='0;
o_pc <= '0;
end else if (i_stall == 1'b0) begin
      o_instr <= i_imem_read;
      o_pc <= pc;
end
    end
  end

endmodule : riscv_core_if
