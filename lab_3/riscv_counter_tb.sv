`timescale 1ns / 1ps

module riscv_counter_tb;

    // Every transition: 16 values of the counter, 2 x 16 x 2 x 2 inputs
    localparam int NB_CASES = 16 * 2 * 16 * 2 * 2;

    logic       i_clk  = 1'b0;
    logic       i_rstn = 1'b0;
    logic       i_load = 1'b0;
    logic [3:0] i_data = '0;
    logic       i_en   = 1'b0;
    logic       i_up   = 1'b0;
    logic [3:0] o_count;

    int errors = 0;
    int checks = 0;

    riscv_counter
        UUT (.i_clk(i_clk), .i_rstn(i_rstn), .i_load(i_load), .i_data(i_data),
             .i_en(i_en), .i_up(i_up), .o_count(o_count));

    always #5ns i_clk = ~i_clk;


    task automatic check(input logic load, input logic [3:0] data,
                         input logic en, input logic up,
                         input logic [3:0] expected, input string name);
        i_load = load;
        i_data = data;
        i_en   = en;
        i_up   = up;
        @(negedge i_clk);
        checks++;
        if (o_count !== expected) begin
            $error("%s: load = %b, data = %h, en = %b, up = %b: o_count = %h, expected %h",
                   name, load, data, en, up, o_count, expected);
            errors++;
        end
    endtask

    initial begin
        i_rstn = 1'b1;
        #1ns i_rstn = 1'b0;
        #1ns;
        if (o_count !== 4'h0) begin
            $error("reset: o_count = %h, expected 0", o_count);
            errors++;
        end
        @(negedge i_clk);
        i_rstn = 1'b1;

        check(1'b1, 4'h9, 1'b0, 1'b0, 4'h9, "load 9");
        check(1'b1, 4'h3, 1'b1, 1'b1, 4'h3, "load 3 with i_en = 1, i_up = 1");
        check(1'b1, 4'hC, 1'b1, 1'b0, 4'hC, "load C with i_en = 1, i_up = 0");
        check(1'b1, 4'h5, 1'b0, 1'b1, 4'h5, "load 5 with i_en = 0, i_up = 1");
        check(1'b0, 4'h0, 1'b1, 1'b1, 4'h6, "count up from 5");
        check(1'b0, 4'h0, 1'b1, 1'b0, 4'h5, "count down from 6");
        check(1'b1, 4'hE, 1'b0, 1'b0, 4'hE, "load E");
        check(1'b0, 4'h0, 1'b1, 1'b1, 4'hF, "count up from E");
        check(1'b0, 4'h0, 1'b1, 1'b1, 4'hF, "count up from F: stays F");
        check(1'b1, 4'h1, 1'b0, 1'b0, 4'h1, "load 1");
        check(1'b0, 4'h0, 1'b1, 1'b0, 4'h0, "count down from 1");
        check(1'b0, 4'h0, 1'b1, 1'b0, 4'h0, "count down from 0: stays 0");
        check(1'b1, 4'h7, 1'b0, 1'b0, 4'h7, "load 7");
        check(1'b0, 4'hA, 1'b0, 1'b1, 4'h7, "hold with i_up = 1");
        check(1'b0, 4'hA, 1'b0, 1'b0, 4'h7, "hold with i_up = 0");

        check(1'b1, 4'h9, 1'b0, 1'b0, 4'h9, "load 9");
        #2ns i_rstn = 1'b0;
        #1ns;
        if (o_count !== 4'h0) begin
            $error("asynchronous reset: o_count = %h, expected 0", o_count);
            errors++;
        end

        if (errors == 0) $display("TEST PASSED: %0d transitions checked", checks);
        else             $display("TEST FAILED: %0d error(s)", errors);
        $finish;
    end

endmodule : riscv_counter_tb
