`timescale 1ns / 1ps

// M1: Use the decoder interface from section 6.2.
module mrb_decoder_ref import mrb_pkg::*; (
  input  logic [ADDR_W-1:0] i_addr,
  output sel_t              o_sel
);

  // D2, M2: Evaluate the address map combinationally.
  always_comb begin
    // Q1, A3, D1: Misaligned and unmapped addresses select ERR.
    o_sel = SEL_ERR;
    if (i_addr[1:0] == 2'b00) begin
      // A1, A2: Each region includes its base and excludes base plus size.
      for (int target = 0; target < NT; target++) begin
        if ((i_addr >= TGT_BASE[target]) &&
            (i_addr < TGT_BASE[target] + TGT_SIZE[target])) begin
          o_sel = sel_t'(target);
        end
      end
    end
  end

endmodule
