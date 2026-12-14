`timescale 1ns / 1ps

// K3, K4: Section 6.2 ports use the package width and selection type.
module mrb_decoder import mrb_pkg::*; (
  input  logic [ADDR_W-1:0] i_addr,
  output sel_t              o_sel
);

  // A1, A2: Power-of-two sizes and aligned bases let the masks remove offsets.
  localparam logic [ADDR_W-1:0] T0_MASK = ~(TGT_SIZE[SEL_T0] - 1'b1);
  localparam logic [ADDR_W-1:0] T1_MASK = ~(TGT_SIZE[SEL_T1] - 1'b1);

  // D1, D2, A3, Q1: Only aligned addresses within a region select a target.
  always_comb begin
    o_sel = SEL_ERR;
    if (i_addr[1:0] == '0) begin
      if ((i_addr & T0_MASK) == TGT_BASE[SEL_T0])
        o_sel = SEL_T0;
      else if ((i_addr & T1_MASK) == TGT_BASE[SEL_T1])
        o_sel = SEL_T1;
    end
  end

endmodule : mrb_decoder
