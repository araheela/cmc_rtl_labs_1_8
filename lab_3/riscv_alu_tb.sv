`timescale 1ns / 1ps

module riscv_alu_tb;

    import riscv_pkg::*;

    localparam int NB_INPUTS = 2 * 2 * 2**SHAMT_WIDTH * 2**XLEN * 2**XLEN;
    localparam int NB_CASES  = 2**ALUOP_WIDTH * NB_INPUTS - NB_INPUTS / 2;

    logic                   i_arith;
    logic                   i_sign;
    logic [ALUOP_WIDTH-1:0] i_opcode;
    logic [SHAMT_WIDTH-1:0] i_shamt;
    logic [XLEN-1:0]        i_src1;
    logic [XLEN-1:0]        i_src2;
    logic [XLEN-1:0]        o_res;

    int errors = 0;
    int checks = 0;

    riscv_alu
        UUT (.i_arith(i_arith), .i_sign(i_sign), .i_opcode(i_opcode),
             .i_shamt(i_shamt), .i_src1(i_src1), .i_src2(i_src2), .o_res(o_res));

    function automatic string opcode_name(input logic [ALUOP_WIDTH-1:0] opcode);
        case (opcode)
            ALUOP_ADD : return "ADD";
            ALUOP_SL  : return "SL";
            ALUOP_SR  : return "SR";
            ALUOP_SLT : return "SLT";
            ALUOP_XOR : return "XOR";
            ALUOP_OR  : return "OR";
            ALUOP_AND : return "AND";
            default   : return "OTHER";
        endcase
    endfunction

    function automatic logic [XLEN-1:0] alu_model(input logic [ALUOP_WIDTH-1:0] opcode,
                                                  input logic arith, input logic sign,
                                                  input logic [SHAMT_WIDTH-1:0] shamt,
                                                  input logic [XLEN-1:0] src1,
                                                  input logic [XLEN-1:0] src2);
        int res;
        int u1, u2, s1, s2;
        u1 = int'(src1);
        u2 = int'(src2);
        s1 = int'($signed(src1));
        s2 = int'($signed(src2));
        case (opcode)
            ALUOP_ADD : begin
                if (sign == 1'b1) begin
                    if (arith == 1'b1) res = s1 - s2; else res = s1 + s2;
                end else begin
                    if (arith == 1'b1) res = u1 - u2; else res = u1 + u2;
                end
            end
            ALUOP_SLT : begin
                if (sign == 1'b1) res = int'(s1 < s2);
                else              res = int'(u1 < u2);
            end
            ALUOP_SL  : res = u1 << shamt;
            ALUOP_SR  : begin
                if (arith == 1'b1) res = s1 >>> shamt;
                else               res = u1 >> shamt;
            end
            ALUOP_XOR : res = u1 ^ u2;
            ALUOP_OR  : res = u1 | u2;
            ALUOP_AND : res = u1 & u2;
            default   : res = u2;
        endcase
        return res[XLEN-1:0];
    endfunction

    task automatic check(input logic [ALUOP_WIDTH-1:0] opcode,
                         input logic arith, input logic sign,
                         input logic [SHAMT_WIDTH-1:0] shamt,
                         input logic [XLEN-1:0] src1, input logic [XLEN-1:0] src2);
        logic [XLEN-1:0] expected;
        i_opcode = opcode;
        i_arith  = arith;
        i_sign   = sign;
        i_shamt  = shamt;
        i_src1   = src1;
        i_src2   = src2;
        #10ns;
        expected = alu_model(opcode, arith, sign, shamt, src1, src2);
        checks++;
        if (o_res !== expected) begin
            $error("%s, arith = %b, sign = %b, shamt = %0d, src1 = %h, src2 = %h: got %h, expected %h",
                   opcode_name(opcode), arith, sign, shamt, src1, src2, o_res, expected);
            errors++;
        end
    endtask

    initial begin
        // Call check() once for every combination of the inputs
        for (int opcode = 0; opcode < 2**ALUOP_WIDTH; opcode++)
            for (int arith = 0; arith < 2; arith++)
                for (int sign = 0; sign < 2; sign++)
                    for (int shamt = 0; shamt < 2**SHAMT_WIDTH; shamt++)
                        for (int src1 = 0; src1 < 2**XLEN; src1++)
                            for (int src2 = 0; src2 < 2**XLEN; src2++)
                                // SLT is only specified with i_arith = 1
                                if (!(opcode == int'(ALUOP_SLT) && arith == 0))
                                    check(ALUOP_WIDTH'(opcode), 1'(arith), 1'(sign),
                                          SHAMT_WIDTH'(shamt), XLEN'(src1), XLEN'(src2));

        if (checks != NB_CASES) begin
            $error("%0d cases checked, expected %0d", checks, NB_CASES);
            errors++;
        end

        if (errors == 0) $display("TEST PASSED: %0d cases checked", checks);
        else             $display("TEST FAILED: %0d error(s)", errors);
        $finish;
    end

endmodule : riscv_alu_tb
