`timescale 1ns / 1ps

// K3, K4, K6: Section 6.3 interface.
module mrb_arbiter import mrb_pkg::*; #(
  parameter int N = 2
) (
  input  logic         i_clk,
  input  logic         i_rstn,
  input  logic [N-1:0] i_req,
  input  logic         i_ack,
  output logic [N-1:0] o_grant
);
  typedef logic [$clog2(N)-1:0] requester_t;
  localparam requester_t LAST_REQUESTER = requester_t'(N - 1);

  requester_t ptr;
  logic held;
  requester_t held_requester;
  logic grant_valid;
  requester_t granted_requester;

  // K1, H4: Combinational grant selection is independent of i_ack.
  always_comb begin : select_grant
    requester_t candidate;

    // B3: A held grant takes precedence regardless of i_req.
    grant_valid = held;
    granted_requester = held_requester;
    candidate = ptr;

    // B2: Visit each requester in circular priority order and take the first.
    for (int offset = 0; offset < N; offset++) begin
      if (!grant_valid && i_req[candidate]) begin
        grant_valid = 1'b1;
        granted_requester = candidate;
      end
      candidate = (candidate == LAST_REQUESTER) ? '0 : candidate + 1'b1;
    end

    // B1, B2: Drive a single grant bit when a requester was selected.
    o_grant = '0;
    if (grant_valid) begin
      o_grant[granted_requester] = 1'b1;
    end
  end

  // K2, R1: All state has an asynchronous active-low reset.
  always_ff @(posedge i_clk or negedge i_rstn) begin
    if (i_rstn == 1'b0) begin
      // B6: Begin at requester zero with no held grant.
      ptr <= '0;
      held <= 1'b0;
      held_requester <= '0;
    end else if (grant_valid) begin // B5: An idle cycle leaves state unchanged.
      if (i_ack) begin
        // B4: Release the grant and give priority to the next requester.
        ptr <= (granted_requester == LAST_REQUESTER) ? '0 : granted_requester + 1'b1;
        held <= 1'b0;
      end else begin
        // B3: Remember the selected requester until acknowledgement.
        held <= 1'b1;
        held_requester <= granted_requester;
      end
    end
  end
endmodule
