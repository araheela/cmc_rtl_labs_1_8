`timescale 1ns / 1ps

module mrb_err_target
  import mrb_pkg::*;
(
  input  logic  i_clk,
  input  logic  i_rstn,
  input  logic  i_req_valid,
  output logic  o_req_ready,
  input  treq_t i_req,
  output logic  o_rsp_valid,
  input  logic  i_rsp_ready,
  output trsp_t o_rsp
);

  logic [TID_W-1:0] req_id;

  // E3, H3, S2: the error payload stays stable until the response transfers.
  assign o_rsp = '{rdata: '0, err: 1'b1, id: req_id};

  // E1, E4: the channel outputs are complementary registers.
  always_ff @(posedge i_clk or negedge i_rstn) begin
    if (i_rstn == 1'b0) begin
      // E5, R1, R2: reset to an empty target.
      o_req_ready <= 1'b1;
      o_rsp_valid <= 1'b0;
      req_id      <= '0;
    end else if (i_req_valid && o_req_ready) begin
      // E2, H1: capture the id on a request handshake.
      o_req_ready <= 1'b0;
      o_rsp_valid <= 1'b1;
      req_id      <= i_req.id;
    end else if (o_rsp_valid && i_rsp_ready) begin
      // E3, H1: free the target on a response handshake.
      o_req_ready <= 1'b1;
      o_rsp_valid <= 1'b0;
    end
  end

endmodule
