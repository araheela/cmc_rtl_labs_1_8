`timescale 1ns / 1ps

module riscv_rf_tb;

    import riscv_pkg::*;

    logic                 i_clk     = 1'b0;
    logic                 i_rstn    = 1'b0;
    logic                 i_we      = 1'b0;
    logic [REG_WIDTH-1:0] i_addr_ra = '0;
    logic [XLEN-1:0]      o_data_ra;
    logic [REG_WIDTH-1:0] i_addr_rb = '0;
    logic [XLEN-1:0]      o_data_rb;
    logic [REG_WIDTH-1:0] i_addr_w  = '0;
    logic [XLEN-1:0]      i_data_w  = '0;

    int errors = 0;
    int checks = 0;

    riscv_rf
        UUT (.i_clk(i_clk), .i_rstn(i_rstn), .i_we(i_we),
             .i_addr_ra(i_addr_ra), .o_data_ra(o_data_ra),
             .i_addr_rb(i_addr_rb), .o_data_rb(o_data_rb),
             .i_addr_w(i_addr_w), .i_data_w(i_data_w));

    always #5ns i_clk = ~i_clk;

    
    task automatic check(input logic we, input logic [REG_WIDTH-1:0] addr_w,
                         input logic [XLEN-1:0] data_w,
                         input logic [REG_WIDTH-1:0] addr_ra, input logic [REG_WIDTH-1:0] addr_rb,
                         input logic [XLEN-1:0] expected_a, input logic [XLEN-1:0] expected_b,
                         input string name);
        i_we      = we;
        i_addr_w  = addr_w;
        i_data_w  = data_w;
        i_addr_ra = addr_ra;
        i_addr_rb = addr_rb;
        @(negedge i_clk);
        checks++;
        if (o_data_ra !== expected_a) begin
            $error("%s: o_data_ra = %h, expected %h", name, o_data_ra, expected_a);
            errors++;
        end
        if (o_data_rb !== expected_b) begin
            $error("%s: o_data_rb = %h, expected %h", name, o_data_rb, expected_b);
            errors++;
        end
    endtask

    initial begin
        @(negedge i_clk);
        i_rstn = 1'b1;

        //     we    addr_w data_w ra     rb     exp_a  exp_b
        check(1'b1, 5'd7,  4'hA,  5'd1,  5'd2,  4'h0,  4'h0,  "write x7, read x1 and x2");
        check(1'b0, 5'd0,  4'h0,  5'd7,  5'd0,  4'hA,  4'h0,  "read x7 and x0");
        // The same features, as a table: one row per vector, applied by a loop
        begin
            typedef struct {
                logic                 we;
                logic [REG_WIDTH-1:0] addr_w;
                logic [XLEN-1:0]      data_w;
                logic [REG_WIDTH-1:0] ra, rb;
                logic [XLEN-1:0]      exp_a, exp_b;
                string                name;
            } vector_t;
            vector_t vectors [] = '{
            //    we    addr_w data_w ra     rb     exp_a  exp_b
                '{1'b1, 5'd31, 4'h5,  5'd7,  5'd0,  4'hA,  4'h0,  "write x31, read x7"},
                '{1'b0, 5'd0,  4'h0,  5'd0,  5'd31, 4'h0,  4'h5,  "read x31 on port b"},
                '{1'b0, 5'd7,  4'hF,  5'd7,  5'd7,  4'hA,  4'hA,  "write x7 with i_we = 0"},
                '{1'b0, 5'd0,  4'h0,  5'd7,  5'd0,  4'hA,  4'h0,  "x7 unchanged"},
                '{1'b1, 5'd0,  4'hF,  5'd7,  5'd31, 4'hA,  4'h5,  "write x0"},
                '{1'b0, 5'd0,  4'h0,  5'd0,  5'd0,  4'h0,  4'h0,  "x0 still reads 0"},
                '{1'b1, 5'd7,  4'h3,  5'd7,  5'd31, 4'h3,  4'h5,  "bypass on port a"},
                '{1'b1, 5'd31, 4'h6,  5'd7,  5'd31, 4'h3,  4'h6,  "bypass on port b"},
                '{1'b1, 5'd2,  4'h9,  5'd2,  5'd2,  4'h9,  4'h9,  "bypass on both ports"},
                '{1'b0, 5'd0,  4'h0,  5'd7,  5'd31, 4'h3,  4'h6,  "no bypass on the next edge"},
                '{1'b1, 5'd0,  4'hF,  5'd0,  5'd0,  4'h0,  4'h0,  "no bypass for x0"}
            };
            foreach (vectors[k])
                check(vectors[k].we, vectors[k].addr_w, vectors[k].data_w,
                      vectors[k].ra, vectors[k].rb,
                      vectors[k].exp_a, vectors[k].exp_b, vectors[k].name);
        end

        if (errors == 0) $display("TEST PASSED: %0d vectors", checks);
        else             $display("TEST FAILED: %0d error(s)", errors);
        $finish;
    end

endmodule : riscv_rf_tb
