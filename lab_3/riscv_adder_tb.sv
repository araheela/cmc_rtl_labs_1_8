`timescale 1ns / 1ps

module riscv_adder_tb;

    import riscv_pkg::*;

    localparam int N        = XLEN;
    localparam int NB_CASES = 2 * 2 * 2**N * 2**N;   // i_sign, i_sub, i_a, i_b

    logic [N-1:0] i_a;
    logic [N-1:0] i_b;
    logic         i_sign;
    logic         i_sub;
    logic [N:0]   o_sum;

    int errors = 0;
    int checks = 0;

    riscv_adder #(.N(N))
        UUT (.i_a(i_a), .i_b(i_b), .i_sign(i_sign), .i_sub(i_sub), .o_sum(o_sum));

    
    function automatic logic [N:0] adder_model(input logic [N-1:0] a, input logic [N-1:0] b,
                                               input logic sign, input logic sub);
        int ia, ib, sum;
        
        ia  = (sign == 1'b1) ? int'($signed(a)) : int'(a);
        ib  = (sign == 1'b1) ? int'($signed(b)) : int'(b);
        sum = (sub  == 1'b1) ? ia - ib : ia + ib;
        return sum[N:0];
    endfunction

    
    task automatic check(input logic [N-1:0] a, input logic [N-1:0] b,
                         input logic sign, input logic sub);
        logic [N:0] expected;
        i_a    = a;
        i_b    = b;
        i_sign = sign;
        i_sub  = sub;
        #10ns;
        expected = adder_model(a, b, sign, sub);
        checks++;
        if (o_sum !== expected) begin
            $error("sign = %b, sub = %b, a = %h, b = %h: got %h, expected %h",
                   sign, sub, a, b, o_sum, expected);
            errors++;
        end
    endtask

    initial begin
        
        for (int sign = 0; sign < 2; sign++)
            for (int sub = 0; sub < 2; sub++)
                for (int a = 0; a < 2**N; a++)
                    for (int b = 0; b < 2**N; b++)
                        check(N'(a), N'(b), 1'(sign), 1'(sub));

        if (checks != NB_CASES) begin
            $error("%0d cases checked, expected %0d", checks, NB_CASES);
            errors++;
        end

        if (errors == 0) $display("TEST PASSED: %0d cases checked", checks);
        else             $display("TEST FAILED: %0d error(s)", errors);
        $finish;
    end

endmodule : riscv_adder_tb
