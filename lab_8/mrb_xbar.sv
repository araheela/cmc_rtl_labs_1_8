`timescale 1ns / 1ps

// K3, K4, K6: Section 6.6 interface.
module mrb_xbar import mrb_pkg::*; (
  input  logic           i_clk,
  input  logic           i_rstn,
  input  logic  [NI-1:0] i_init_req_valid,
  output logic  [NI-1:0] o_init_req_ready,
  input  ireq_t [NI-1:0] i_init_req,
  output logic  [NI-1:0] o_init_rsp_valid,
  input  logic  [NI-1:0] i_init_rsp_ready,
  output irsp_t [NI-1:0] o_init_rsp,
  output logic  [NT-1:0] o_tgt_req_valid,
  input  logic  [NT-1:0] i_tgt_req_ready,
  output treq_t [NT-1:0] o_tgt_req,
  input  logic  [NT-1:0] i_tgt_rsp_valid,
  output logic  [NT-1:0] o_tgt_rsp_ready,
  input  trsp_t [NT-1:0] i_tgt_rsp
);
  // K1, K2, X11: All state resides in the submodules.
  sel_t  [NI-1:0] request_dest;
  logic  [NS-1:0][NI-1:0] request_grant;
  logic  [NS-1:0] dest_req_valid, dest_req_ready;
  treq_t [NS-1:0] dest_req;

  logic  [NI-1:0][NS-1:0] response_grant;
  logic  [NS-1:0] source_rsp_valid, source_rsp_ready;
  trsp_t [NS-1:0] source_rsp;

  for (genvar i = 0; i < NI; i++) begin : g_initiator
    logic [NS-1:0] request_ready;
    logic [NS-1:0] response_request;
    irsp_t response_payload;

    // X2: Decode the request address for this initiator.
    mrb_decoder u_decoder (
      .i_addr (i_init_req[i].addr),
      .o_sel  (request_dest[i])
    );

    for (genvar s = 0; s < NS; s++) begin : g_route
      // X5: Only the decoded destination can accept this request.
      assign request_ready[s] = (request_dest[i] == sel_t'(s)) &&
                                request_grant[s][i] && dest_req_ready[s];
      // X1, X8: Send each valid response to the initiator in its id.
      assign response_request[s] = source_rsp_valid[s] &&
                                   (source_rsp[s].id[TID_W-1:IID_W] == IDX_W'(i));
    end
    assign o_init_req_ready[i] = |request_ready;

    // X8, X10: Acknowledge the response arbiter on the initiator handshake.
    mrb_arbiter #(.N(NS)) u_response_arbiter (
      .i_clk   (i_clk),
      .i_rstn  (i_rstn),
      .i_req   (response_request),
      .i_ack   (o_init_rsp_valid[i] && i_init_rsp_ready[i]),
      .o_grant (response_grant[i])
    );

    // X1, X9: Forward the granted payload with its original initiator id.
    assign o_init_rsp_valid[i] = |response_grant[i];
    assign o_init_rsp[i] = response_payload;
    always_comb begin
      response_payload = '0;
      for (int s = 0; s < NS; s++) begin
        if (response_grant[i][s]) begin
          response_payload.rdata = source_rsp[s].rdata;
          response_payload.err   = source_rsp[s].err;
          response_payload.id    = source_rsp[s].id[IID_W-1:0];
        end
      end
    end
  end

  for (genvar d = 0; d < NS; d++) begin : g_destination
    logic [NI-1:0] request_candidates;
    treq_t request_payload;

    for (genvar i = 0; i < NI; i++) begin : g_route
      // X3: Only valid requests decoded to this destination contend here.
      assign request_candidates[i] = i_init_req_valid[i] &&
                                     (request_dest[i] == sel_t'(d));
    end

    // X3, X5: Acknowledge the request arbiter on the destination handshake.
    mrb_arbiter #(.N(NI)) u_request_arbiter (
      .i_clk   (i_clk),
      .i_rstn  (i_rstn),
      .i_req   (request_candidates),
      .i_ack   (dest_req_valid[d] && dest_req_ready[d]),
      .o_grant (request_grant[d])
    );

    // X1, X4: Forward the granted payload with its initiator index prepended.
    assign dest_req_valid[d] = |request_grant[d];
    assign dest_req[d] = request_payload;
    always_comb begin
      request_payload = '0;
      for (int i = 0; i < NI; i++) begin
        if (request_grant[d][i]) begin
          request_payload.addr  = i_init_req[i].addr;
          request_payload.we    = i_init_req[i].we;
          request_payload.wdata = i_init_req[i].wdata;
          request_payload.id    = {IDX_W'(i), i_init_req[i].id};
        end
      end
    end
  end

  for (genvar s = 0; s < NS; s++) begin : g_source
    logic [NI-1:0] response_ready;

    for (genvar i = 0; i < NI; i++) begin : g_route
      // X10: Only the initiator named in the response id can accept it.
      assign response_ready[i] = (source_rsp[s].id[TID_W-1:IID_W] == IDX_W'(i)) &&
                                 response_grant[i][s] && i_init_rsp_ready[i];
    end
    assign source_rsp_ready[s] = |response_ready;
  end

  for (genvar t = 0; t < NT; t++) begin : g_target
    // X6, X13: Buffer requests on their way to the decoded target.
    mrb_slice #(.WIDTH($bits(treq_t))) u_request_slice (
      .i_clk   (i_clk),
      .i_rstn  (i_rstn),
      .i_valid (dest_req_valid[t]),
      .o_ready (dest_req_ready[t]),
      .i_data  (dest_req[t]),
      .o_valid (o_tgt_req_valid[t]),
      .i_ready (i_tgt_req_ready[t]),
      .o_data  (o_tgt_req[t])
    );

    // X7, X15: Buffer target responses before routing them to initiators.
    mrb_slice #(.WIDTH($bits(trsp_t))) u_response_slice (
      .i_clk   (i_clk),
      .i_rstn  (i_rstn),
      .i_valid (i_tgt_rsp_valid[t]),
      .o_ready (o_tgt_rsp_ready[t]),
      .i_data  (i_tgt_rsp[t]),
      .o_valid (source_rsp_valid[t]),
      .i_ready (source_rsp_ready[t]),
      .o_data  (source_rsp[t])
    );
  end

  // X6, X7, X14: Connect ERR directly to its request arbiter and response route.
  mrb_err_target u_err_target (
    .i_clk       (i_clk),
    .i_rstn      (i_rstn),
    .i_req_valid (dest_req_valid[SEL_ERR]),
    .o_req_ready (dest_req_ready[SEL_ERR]),
    .i_req       (dest_req[SEL_ERR]),
    .o_rsp_valid (source_rsp_valid[SEL_ERR]),
    .i_rsp_ready (source_rsp_ready[SEL_ERR]),
    .o_rsp       (source_rsp[SEL_ERR])
  );
endmodule
