`timescale 1ns / 1ps

// M1, K3, K4, K6: Match the Section 6.5 interface.
module mrb_err_target_ref import mrb_pkg::*; (
  input  logic  i_clk,
  input  logic  i_rstn,
  input  logic  i_req_valid,
  output logic  o_req_ready,
  input  treq_t i_req,
  output logic  o_rsp_valid,
  input  logic  i_rsp_ready,
  output trsp_t o_rsp
);
  // E1, E4, M2: The registered handshake outputs represent the empty and
  // occupied states of the single transaction slot.
  // E5, R1, R2, K1, K2: Reset the slot to empty and clear response valid.
  always_ff @(posedge i_clk or negedge i_rstn) begin
    if (i_rstn == 1'b0) begin
      o_req_ready <= 1'b1;
      o_rsp_valid <= 1'b0;
      o_rsp       <= '0;
    end else if (i_req_valid && o_req_ready) begin
      // H1, E2, E3, S2: Save the matching error response on acceptance.
      o_req_ready <= 1'b0;
      o_rsp_valid <= 1'b1;
      o_rsp       <= '{rdata: '0, err: 1'b1, id: i_req.id};
    end else if (o_rsp_valid && i_rsp_ready) begin
      // H1, E3: Free the slot when the response is accepted.
      o_req_ready <= 1'b1;
      o_rsp_valid <= 1'b0;
    end
    // H2, H3: Until acceptance, a pending response remains valid and stable.
    // H6, M3: The saved response payload is immaterial when valid is low.
  end
endmodule
