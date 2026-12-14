`timescale 1ns / 1ps

module riscv_pc
  import riscv_pkg::*;
(
  input  logic            i_clk,
  input  logic            i_rstn,
  input  logic            i_stall,
  input  logic            i_transfer,
  input  logic [XLEN-1:0] i_target,
  output logic [XLEN-1:0] o_pc,
  output logic [XLEN-1:0] o_next_pc               // Value loaded on the next edge
);

  logic [XLEN-1:0] pc;
  logic [XLEN-1:0] next_pc;

  // Output
  assign o_pc = pc;
  assign o_next_pc = next_pc;

//--------------------------------------
//--------- COMPLETE FROM HERE ---------

// Next value

assign next_pc = i_stall ? pc : i_transfer ? i_target :pc + ADDR_INCR;



//reg
  always_ff @(posedge i_clk or negedge i_rstn) begin
    if (i_rstn == 1'b0)   pc <= '0;
    else                  pc <= next_pc;
    
  end 


endmodule : riscv_pc
