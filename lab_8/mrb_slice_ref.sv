`timescale 1ns / 1ps

// M1, K3, K4: Match the slice interface in section 6.4.
module mrb_slice_ref import mrb_pkg::*; #(
  parameter int WIDTH = 8
) (
  input  logic             i_clk,
  input  logic             i_rstn,
  input  logic             i_valid,
  output logic             o_ready,
  input  logic [WIDTH-1:0] i_data,
  output logic             o_valid,
  input  logic             i_ready,
  output logic [WIDTH-1:0] o_data
);

  localparam int DEPTH = 2;
  localparam int COUNT_W = $clog2(DEPTH + 1);
  localparam logic [COUNT_W-1:0] FULL = COUNT_W'(DEPTH);

  // M2: Keep the FIFO in order, with the oldest word in slot zero.
  logic [WIDTH-1:0] words [0:DEPTH-1];
  logic [COUNT_W-1:0] count, next_count;
  logic push, pop;

  // H1, L3: Both handshakes use the current output flags.
  assign push = i_valid && o_ready;
  assign pop = o_valid && i_ready;

  always_comb begin
    case ({push, pop})
      2'b10: next_count = count + 1'b1;
      2'b01: next_count = count - 1'b1;
      default: next_count = count;
    endcase
  end

  // L1, L4: The oldest word drives the payload directly from storage.
  assign o_data = words[0];

  always_ff @(posedge i_clk or negedge i_rstn) begin
    if (i_rstn == 1'b0) begin
      // K2, R1, R2, L5: Reset every register and advertise an empty FIFO.
      words[0] <= '0;
      words[1] <= '0;
      count <= '0;
      o_valid <= 1'b0;
      o_ready <= 1'b1;
    end else begin
      // L1, L2, L4: Register the flags for the resulting occupancy.
      count <= next_count;
      o_valid <= (next_count != '0);
      o_ready <= (next_count != FULL);

      // L3: An input-only transfer appends at the current occupancy.
      case ({push, pop})
        2'b10: words[count[0]] <= i_data;
        2'b01: words[0] <= words[1];
        // L1, L2: Both transfers can occur only with one word held.
        2'b11: words[0] <= i_data;
        default: begin end
      endcase
    end
  end

endmodule
