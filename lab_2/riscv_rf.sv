`timescale 1ns / 1ps

module riscv_rf
  import riscv_pkg::*;
(
  input  logic                 i_clk,
  input  logic                 i_rstn,
  input  logic                 i_we,
  input  logic [REG_WIDTH-1:0] i_addr_ra,
  output logic [XLEN-1:0]      o_data_ra,
  input  logic [REG_WIDTH-1:0] i_addr_rb,
  output logic [XLEN-1:0]      o_data_rb,
  input  logic [REG_WIDTH-1:0] i_addr_w,
  input  logic [XLEN-1:0]      i_data_w
);

  // Register file: REG_NB registers of XLEN bits
  typedef logic [XLEN-1:0] rf_t [0:REG_NB-1];
  rf_t regfile;

  logic [XLEN-1:0] wb_data, ra, rb;
  logic            fwd_a, fwd_b;

  // Outputs: bypass value or array value
  assign o_data_ra = fwd_a ? wb_data : ra;
  assign o_data_rb = fwd_b ? wb_data : rb;

  always_ff @(posedge i_clk or negedge i_rstn) begin : p_rf
    if (!i_rstn) begin
      regfile <= '{default: '0};
      {ra, rb, wb_data, fwd_a, fwd_b} <= '0;
    end else begin
      if (i_we && i_addr_w != REG_X0)
        regfile[i_addr_w] <= i_data_w;
      ra      <= regfile[i_addr_ra];
      rb      <= regfile[i_addr_rb];
      wb_data <= i_data_w;
      fwd_a   <= i_we && (i_addr_w != REG_X0) && (i_addr_w == i_addr_ra);
      fwd_b   <= i_we && (i_addr_w != REG_X0) && (i_addr_w == i_addr_rb);
    end
  end : p_rf

endmodule : riscv_rf

