`timescale 1ns / 1ps

// K3, K4, K6: Section 6.7 interface.
module mrb_checker import mrb_pkg::*; #(
  parameter int ID_W = IID_W,
  parameter bit DUT_IS_TARGET = 1'b1
) (
  input logic              i_clk,
  input logic              i_rstn,
  input logic              i_req_valid,
  input logic              i_req_ready,
  input logic [ADDR_W-1:0] i_req_addr,
  input logic              i_req_we,
  input logic [DATA_W-1:0] i_req_wdata,
  input logic [ID_W-1:0]   i_req_id,
  input logic              i_rsp_valid,
  input logic              i_rsp_ready,
  input logic [DATA_W-1:0] i_rsp_rdata,
  input logic              i_rsp_err,
  input logic [ID_W-1:0]   i_rsp_id
);
  localparam int NUM_IDS = 2 ** ID_W;

  logic req_handshake;
  logic rsp_handshake;
  logic [NUM_IDS-1:0] outstanding;
  logic [NUM_IDS-1:0] outstanding_write;

  // H1: A transfer occurs when valid and ready are both sampled high.
  assign req_handshake = i_req_valid && i_req_ready;
  assign rsp_handshake = i_rsp_valid && i_rsp_ready;

  // C5, I2: Track each accepted request through its response handshake.
  // K2, R1: Clear both maps on asynchronous active-low reset.
  always_ff @(posedge i_clk or negedge i_rstn) begin
    if (i_rstn == 1'b0) begin
      outstanding       <= '0;
      outstanding_write <= '0;
    end else begin
      if (req_handshake) begin
        outstanding[i_req_id]       <= 1'b1;
        outstanding_write[i_req_id] <= i_req_we;
      end
      if (rsp_handshake) begin
        outstanding[i_rsp_id]       <= 1'b0;
        outstanding_write[i_rsp_id] <= 1'b0;
      end
    end
  end

  // C1, C4, H2, H3: Hold the full request through the handshake edge.
  property p_req_hold;
    @(posedge i_clk) disable iff (i_rstn == 1'b0)
      (i_req_valid && !i_req_ready) |=>
        (i_req_valid && $stable({i_req_addr, i_req_we, i_req_wdata, i_req_id}));
  endproperty

  // C1, C4, R2: Check request valid during reset.
  property p_req_reset;
    @(posedge i_clk) (i_rstn == 1'b0) |-> (i_req_valid == 1'b0);
  endproperty

  // C1, C4, I3: A presented request must use an available id.
  property p_req_id_available;
    @(posedge i_clk) disable iff (i_rstn == 1'b0)
      i_req_valid |-> !outstanding[i_req_id];
  endproperty

  // C2, C4, H2, H3: Hold the full response through the handshake edge.
  property p_rsp_hold;
    @(posedge i_clk) disable iff (i_rstn == 1'b0)
      (i_rsp_valid && !i_rsp_ready) |=>
        (i_rsp_valid && $stable({i_rsp_rdata, i_rsp_err, i_rsp_id}));
  endproperty

  // C2, C4, R2: Check response valid during reset.
  property p_rsp_reset;
    @(posedge i_clk) (i_rstn == 1'b0) |-> (i_rsp_valid == 1'b0);
  endproperty

  // C2, C4, I4: A presented response must name an outstanding request.
  property p_rsp_id_outstanding;
    @(posedge i_clk) disable iff (i_rstn == 1'b0)
      i_rsp_valid |-> outstanding[i_rsp_id];
  endproperty

  // C2, C4, S1: A response to a write carries zero read data.
  property p_rsp_write_data;
    @(posedge i_clk) disable iff (i_rstn == 1'b0)
      (i_rsp_valid && outstanding_write[i_rsp_id]) |-> (i_rsp_rdata == '0);
  endproperty

  // C2, C4, S2: An error response carries zero read data.
  property p_rsp_error_data;
    @(posedge i_clk) disable iff (i_rstn == 1'b0)
      (i_rsp_valid && i_rsp_err) |-> (i_rsp_rdata == '0);
  endproperty

  // C3: Assume the peer's obligations and assert the DUT's obligations.
  generate
    if (DUT_IS_TARGET) begin : g_target
      req_hold:           assume property (p_req_hold);
      req_reset:          assume property (p_req_reset);
      req_id_available:   assume property (p_req_id_available);

      rsp_hold:           assert property (p_rsp_hold);
      rsp_reset:          assert property (p_rsp_reset);
      rsp_id_outstanding: assert property (p_rsp_id_outstanding);
      rsp_write_data:     assert property (p_rsp_write_data);
      rsp_error_data:     assert property (p_rsp_error_data);
    end else begin : g_initiator
      req_hold:           assert property (p_req_hold);
      req_reset:          assert property (p_req_reset);
      req_id_available:   assert property (p_req_id_available);

      rsp_hold:           assume property (p_rsp_hold);
      rsp_reset:          assume property (p_rsp_reset);
      rsp_id_outstanding: assume property (p_rsp_id_outstanding);
      rsp_write_data:     assume property (p_rsp_write_data);
      rsp_error_data:     assume property (p_rsp_error_data);
    end
  endgenerate

  // C4, C6: Cover read and write completion and full id occupancy.
  read_complete: cover property (
    @(posedge i_clk) disable iff (i_rstn == 1'b0)
      rsp_handshake && outstanding[i_rsp_id] && !outstanding_write[i_rsp_id]
  );
  write_complete: cover property (
    @(posedge i_clk) disable iff (i_rstn == 1'b0)
      rsp_handshake && outstanding[i_rsp_id] && outstanding_write[i_rsp_id]
  );
  all_ids_outstanding: cover property (
    @(posedge i_clk) disable iff (i_rstn == 1'b0)
      (&outstanding)
  );
endmodule
