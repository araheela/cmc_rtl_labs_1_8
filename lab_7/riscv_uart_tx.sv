`timescale 1ns / 1ps

// UART transmitter, 8N1: a start bit (0), 8 data bits LSB first, a stop bit (1).
// Each bit lasts CLKS_PER_BIT clock cycles. The line is 1 when idle.
module riscv_uart_tx #(
  parameter int CLKS_PER_BIT = 16                // Clock frequency / baud rate, >= 2
) (
  input  logic       i_clk,
  input  logic       i_rstn,
  input  logic       i_valid,                    // Send i_data, taken when o_ready = 1
  input  logic [7:0] i_data,
  output logic       o_ready,                    // Idle: can take a new byte
  output logic       o_tx                        // Serial line
);

  localparam int CNT_WIDTH = $clog2(CLKS_PER_BIT);

  typedef enum logic [1:0] {IDLE, START, DATA, STOP} state_t;

  state_t                          state;
  logic [7:0]                      shift;        // Byte being sent, LSB first
  logic [2:0]                      bit_cnt;      // Data bit being sent
  logic [CNT_WIDTH-1:0]            clk_cnt;      // Clock cycles in the current bit
  logic                            bit_done;     // Last cycle of the current bit

  assign bit_done = (clk_cnt == CNT_WIDTH'(CLKS_PER_BIT - 1));
  assign o_ready  = (state == IDLE);

  //----------------------------------------------------------------------------
  // STATE MACHINE
  //----------------------------------------------------------------------------
  always_ff @(posedge i_clk or negedge i_rstn) begin : p_fsm
    if (i_rstn == 1'b0) begin
      state   <= IDLE;
      shift   <= '0;
      bit_cnt <= '0;
      clk_cnt <= '0;
    end else begin
      // Count the cycles of a bit, restart at each new bit
      if (state == IDLE || bit_done == 1'b1) begin
        clk_cnt <= '0;
      end else begin
        clk_cnt <= clk_cnt + 1'b1;
      end

      case (state)
        IDLE : begin
          if (i_valid == 1'b1) begin
            shift <= i_data;
            state <= START;
          end
        end
        START : begin
          if (bit_done == 1'b1) begin
            bit_cnt <= '0;
            state   <= DATA;
          end
        end
        DATA : begin
          if (bit_done == 1'b1) begin
            shift   <= shift >> 1;
            bit_cnt <= bit_cnt + 1'b1;
            if (bit_cnt == 3'd7) begin
              state <= STOP;
            end
          end
        end
        STOP : begin
          // Always back to IDLE: a new byte is only taken while o_ready = 1
          if (bit_done == 1'b1) begin
//if (i_valid == 1'b1) begin
//shift <= i_data;
//state <= START ;
//end else begin
            state <= IDLE;
          end
        end
//end
        default : state <= IDLE;
      endcase
    end
  end : p_fsm

  //----------------------------------------------------------------------------
  // OUTPUT
  //----------------------------------------------------------------------------
  always_comb begin : p_tx
    case (state)
      START   : o_tx = 1'b0;
      DATA    : o_tx = shift[0];
      default : o_tx = 1'b1;                     // IDLE, STOP
    endcase
  end : p_tx

endmodule : riscv_uart_tx
