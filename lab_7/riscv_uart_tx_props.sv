`timescale 1ns / 1ps

// Properties of the UART transmitter (Section 3). The bind statement at the
// end of the file instantiates this module inside every transmitter, without
// modifying its RTL. Each port has the name of the signal of the transmitter
// it observes, so that .* connects them all, the internal counter included.
module riscv_uart_tx_props #(
  parameter int CLKS_PER_BIT = 16
) (
  input logic                            i_clk,
  input logic                            i_rstn,
  input logic                            i_valid,
  input logic [7:0]                      i_data,
  input logic                            o_ready,
  input logic                            o_tx,
  input logic [$clog2(CLKS_PER_BIT)-1:0] clk_cnt  // Cycle counter of the transmitter
);

  localparam int CNT_WIDTH = $clog2(CLKS_PER_BIT);

  // Every property is sampled on the rising edge of the clock, and is not
  // checked during a reset
  default clocking @(posedge i_clk); endclocking
  default disable iff (i_rstn == 1'b0);

  //----------------------------------------------------------------------------
  // REFERENCE MODEL
  //----------------------------------------------------------------------------
  // What the specification says about a frame, written from the frame format
  // only: a frame starts on the cycle after a byte is taken, and has 10 bits
  // (start, 8 data bits LSB first, stop) of CLKS_PER_BIT cycles each. This
  // code is not hardware: it only gives the properties the values to expect.
  logic                 ref_busy;                // A frame is being sent
  logic [7:0]           ref_byte;                // Byte taken at the start of the frame
  logic [3:0]           ref_bit;                 // Bit of the frame: 0 start, 1-8 data, 9 stop
  logic [CNT_WIDTH-1:0] ref_cnt;                 // Cycle in the current bit
  logic                 ref_last;                // Last cycle of the frame
  logic                 ref_tx;                  // Expected value of the line

  assign ref_last = ref_busy && (ref_bit == 4'd9) && (ref_cnt == CNT_WIDTH'(CLKS_PER_BIT - 1));

  always_ff @(posedge i_clk or negedge i_rstn) begin : p_ref
    if (i_rstn == 1'b0) begin
      ref_busy <= 1'b0;
      ref_byte <= '0;
      ref_bit  <= '0;
      ref_cnt  <= '0;
    end else if (ref_busy == 1'b1) begin
      if (ref_cnt == CNT_WIDTH'(CLKS_PER_BIT - 1)) begin
        ref_cnt <= '0;
        if (ref_bit == 4'd9) begin
          ref_bit  <= '0;
          ref_busy <= 1'b0;
        end else begin
          ref_bit <= ref_bit + 1'b1;
        end
      end else begin
        ref_cnt <= ref_cnt + 1'b1;
      end
    end else if (o_ready == 1'b1 && i_valid == 1'b1) begin
      ref_busy <= 1'b1;
      ref_byte <= i_data;
    end
  end : p_ref

  always_comb begin : p_ref_tx
    if (ref_busy == 1'b0 || ref_bit == 4'd9) begin
      ref_tx = 1'b1;                             // Idle line, stop bit
    end else if (ref_bit == 4'd0) begin
      ref_tx = 1'b0;                             // Start bit
    end else begin
      ref_tx = ref_byte[3'(ref_bit - 4'd1)];     // Data bits, LSB first
    end
  end : p_ref_tx

  //----------------------------------------------------------------------------
  // ASSERTIONS
  //----------------------------------------------------------------------------
  // R1: when the transmitter is ready, the line is idle (1)
  a_idle_line : assert property (o_ready |-> o_tx);

  // R2: a byte is taken when i_valid and o_ready are both 1, and the frame
  // starts on the next cycle; without i_valid, the transmitter stays ready.
  // o_ready and o_tx come from the state register, hence |=>.
  a_start     : assert property (o_ready && i_valid |=> !o_ready && !o_tx);
  a_stay_idle : assert property (o_ready && !i_valid |=> o_ready);

  // R3: during a frame, the transmitter is busy and the line carries the
  // bits of the byte taken. As the model ignores i_valid during a frame, a
  // byte presented then cannot change the frame either (R4).
  a_frame_busy : assert property (ref_busy |-> !o_ready);
  a_frame_line : assert property (ref_busy |-> o_tx == ref_tx);

  // R5: after the last cycle of the stop bit, the transmitter is ready again
  a_frame_end : assert property ($fell(ref_busy) |-> o_ready);

  //----------------------------------------------------------------------------
  // COVERS
  //----------------------------------------------------------------------------
  // The scenarios the assertions must see: if one of them is unreachable, the
  // assertions about it are proven for nothing (Section 3.6)
  c_valid_busy : cover property (!o_ready && i_valid);
  c_back2back  : cover property ($rose(o_ready) && i_valid);

  // With CLKS_PER_BIT = 3, the counter has 2 bits and never reaches 3
  // (Section 3.7)
  c_cnt_unused : cover property (clk_cnt > CNT_WIDTH'(CLKS_PER_BIT - 1));

  //----------------------------------------------------------------------------
  // LIVENESS (Section 3.8)
  //----------------------------------------------------------------------------
  // A frame always ends: the transmitter only depends on its own counters,
  // so no assumption is needed
  a_live_frame : assert property (!o_ready |-> s_eventually o_ready);

  // A byte presented is eventually taken, or withdrawn. The stronger property
  // "eventually taken" needs the producer to keep i_valid until o_ready: the
  // specification does not ask for it, and the testbench of lab 2 does not do
  // it (it presents a byte during a frame for one cycle only).
  a_live_req : assert property (i_valid |-> s_eventually (o_ready || !i_valid));

endmodule : riscv_uart_tx_props

bind riscv_uart_tx riscv_uart_tx_props #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_props (.*);
