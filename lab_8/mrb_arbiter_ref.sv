`timescale 1ns / 1ps

// M1, K3, K4, K6: Match the Section 6.3 interface.
module mrb_arbiter_ref import mrb_pkg::*; #(
  parameter int N = 2
) (
  input  logic         i_clk,
  input  logic         i_rstn,
  input  logic [N-1:0] i_req,
  input  logic         i_ack,
  output logic [N-1:0] o_grant
);
  // M2: Track grant presence separately from requester indices.
  typedef logic [$clog2(N)-1:0] requester_index_t;
  typedef logic [$clog2(N):0] scan_count_t;
  localparam requester_index_t LAST_REQUESTER = requester_index_t'(N - 1);
  requester_index_t ptr;
  requester_index_t held_requester;
  requester_index_t granted_requester;
  logic held;
  logic grant_valid;

  // K1, B2, B3: Use the held index or scan in round-robin order.
  always_comb begin
    requester_index_t candidate;
    grant_valid = held;
    granted_requester = held_requester;
    candidate = ptr;
    if (!held) begin
      for (scan_count_t offset = '0; offset < scan_count_t'(N); offset++) begin
        if (!grant_valid && i_req[candidate]) begin
          grant_valid = 1'b1;
          granted_requester = candidate;
        end
        candidate = (candidate == LAST_REQUESTER) ? '0 : candidate + 1'b1;
      end
    end

    // B1: Set only the selected bit, if any.
    o_grant = '0;
    if (grant_valid)
      o_grant[granted_requester] = 1'b1;
  end

  // K2, R1, B6: Reset the priority pointer and clear the held state.
  always_ff @(posedge i_clk or negedge i_rstn) begin
    if (i_rstn == 1'b0) begin
      ptr <= '0;
      held_requester <= '0;
      held <= 1'b0;
    end else if (grant_valid) begin
      // B4: Advance past the acknowledged requester and release the grant.
      if (i_ack) begin
        ptr <= (granted_requester == LAST_REQUESTER) ? '0 : granted_requester + 1'b1;
        held <= 1'b0;
      end else begin
        // B3: Keep the grant until it is acknowledged.
        held_requester <= granted_requester;
        held <= 1'b1;
      end
    end
    // B5: An acknowledgment without a grant has no effect.
  end
endmodule
