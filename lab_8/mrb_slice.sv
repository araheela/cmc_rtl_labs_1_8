`timescale 1ns / 1ps

// K3, K4, K6: Section 6.4 interface.
module mrb_slice import mrb_pkg::*; #(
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
  logic [WIDTH-1:0] second_word;
  logic push, pop;

  // K1, H1, L3: Determine the two handshakes independently.
  assign push = i_valid && o_ready;
  assign pop  = o_valid && i_ready;

  // K2, L4, R1: Register the oldest word and both handshake outputs.
  always_ff @(posedge i_clk or negedge i_rstn) begin
    if (i_rstn == 1'b0) begin
      // L5, R2: The empty slice is ready and has no valid output.
      o_ready     <= 1'b1;
      o_valid     <= 1'b0;
      o_data      <= '0;
      second_word <= '0;
    end else begin
      case ({push, pop})
        2'b10: begin
          if (o_valid) begin
            // L2, L3: Append the second word and mark the slice full.
            second_word <= i_data;
            o_ready     <= 1'b0;
          end else begin
            // L1, L3: The first word is immediately the oldest.
            o_data  <= i_data;
            o_valid <= 1'b1;
          end
        end
        2'b01: begin
          if (o_ready) begin
            // L1, L3: Removing the only word empties the slice.
            o_valid <= 1'b0;
          end else begin
            // L1, L2, L3: Promote the second word and free its slot.
            o_data  <= second_word;
            o_ready <= 1'b1;
          end
        end
        2'b11: begin
          // L1, L3: Both handshakes require one word. Replace that word.
          o_data <= i_data;
        end
        default: begin
          // H2, H3: Keep the oldest word and its valid bit while stalled.
        end
      endcase
    end
  end
endmodule
