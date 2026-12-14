`timescale 1ns / 1ps

module riscv_alu_tb;

    import riscv_pkg::*;

    // Number of transactions of each phase of the test
    localparam int NB_TXNS = 2000;

    // Corner values of an operand
    localparam logic [XLEN-1:0] ZERO     = '0;                       // 0
    localparam logic [XLEN-1:0] MAX_POS  = {1'b0, {(XLEN-1){1'b1}}}; // Largest positive
    localparam logic [XLEN-1:0] MIN_NEG  = {1'b1, {(XLEN-1){1'b0}}}; // Smallest negative
    localparam logic [XLEN-1:0] ALL_ONES = '1;                       // -1, or largest unsigned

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

    //--------------------------------------------------------------------------
    // Transaction: one set of inputs of the ALU, with the rules that a random
    // set of inputs must follow
    //--------------------------------------------------------------------------
    class alu_txn;
        rand logic [ALUOP_WIDTH-1:0] opcode;
        rand logic                   arith;
        rand logic                   sign;
        rand logic [SHAMT_WIDTH-1:0] shamt;
        rand logic [XLEN-1:0]        src1;
        rand logic [XLEN-1:0]        src2;

        // Legal inputs only: SLT is only specified with arith = 1
        constraint c_legal {
            opcode == ALUOP_SLT -> arith == 1'b1;
        }

        // Each corner value 1 time in 10; the other values are split between
        // positive and negative ones. Taking both operands among the corners
        // also makes src1 == src2 frequent.
        constraint c_corners {
            src1 dist { ZERO := 1, MAX_POS := 1, MIN_NEG := 1, ALL_ONES := 1,
                        [ZERO+1 : MAX_POS-1]    :/ 3,
                        [MIN_NEG+1 : ALL_ONES-1] :/ 3 };
            src2 dist { ZERO := 1, MAX_POS := 1, MIN_NEG := 1, ALL_ONES := 1,
                        [ZERO+1 : MAX_POS-1]    :/ 3,
                        [MIN_NEG+1 : ALL_ONES-1] :/ 3 };
        }
    endclass : alu_txn

    //--------------------------------------------------------------------------
    // Functional coverage: the cases of the specification that the test must
    // try at least once. The coverpoints read the inputs of the ALU; check()
    // samples them once per transaction.
    //--------------------------------------------------------------------------
    covergroup alu_cg;
        // Every operation
        cp_opcode : coverpoint i_opcode {
            bins add   = {ALUOP_ADD};
            bins sl    = {ALUOP_SL};
            bins sr    = {ALUOP_SR};
            bins slt   = {ALUOP_SLT};
            bins xor_  = {ALUOP_XOR};
            bins or_   = {ALUOP_OR};
            bins and_  = {ALUOP_AND};
            bins other = {ALUOP_OTHER};
        }
        cp_arith : coverpoint i_arith;
        cp_sign  : coverpoint i_sign;
        // Shift by 0, by the maximum, and by anything in between
        cp_shamt : coverpoint i_shamt {
            bins zero   = {0};
            bins middle = {[1 : XLEN-2]};
            bins max    = {XLEN-1};
        }
        // Corner values of the operands, and the two ranges between them
        cp_src1 : coverpoint i_src1 {
            bins zero     = {ZERO};
            bins pos      = {[ZERO+1 : MAX_POS-1]};
            bins max_pos  = {MAX_POS};
            bins min_neg  = {MIN_NEG};
            bins neg      = {[MIN_NEG+1 : ALL_ONES-1]};
            bins all_ones = {ALL_ONES};
        }
        cp_src2 : coverpoint i_src2 {
            bins zero     = {ZERO};
            bins pos      = {[ZERO+1 : MAX_POS-1]};
            bins max_pos  = {MAX_POS};
            bins min_neg  = {MIN_NEG};
            bins neg      = {[MIN_NEG+1 : ALL_ONES-1]};
            bins all_ones = {ALL_ONES};
        }
        // Equal operands: the boundary of SLT
        cp_equal : coverpoint (i_src1 == i_src2) {
            bins different = {1'b0};
            bins equal     = {1'b1};
        }
        // Every operation with every value of arith and sign, except SLT with
        // arith = 0, which is not specified
        x_op : cross cp_opcode, cp_arith, cp_sign {
            ignore_bins slt_arith_0 = binsof(cp_opcode.slt) &&
                                      binsof(cp_arith) intersect {1'b0};
        }
        // Every pair of operand classes
        x_src : cross cp_src1, cp_src2;
    endgroup : alu_cg

    alu_cg cov = new();

    // Name of an opcode, for the error messages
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

    // Reference model: the value o_res must have for the given inputs.
    // Arithmetic, comparisons and shifts are computed with 64-bit integers
    // (longint): an int has 32 bits, too few to hold a 32-bit unsigned value.
    function automatic logic [XLEN-1:0] alu_model(input logic [ALUOP_WIDTH-1:0] opcode,
                                                  input logic arith, input logic sign,
                                                  input logic [SHAMT_WIDTH-1:0] shamt,
                                                  input logic [XLEN-1:0] src1,
                                                  input logic [XLEN-1:0] src2);
        longint u1, u2;   // Unsigned values of the operands
        longint s1, s2;   // Signed values of the operands
        longint a, b;     // Operands of ADD and SLT, selected by i_sign
        longint res;
        u1 = longint'(src1);
        u2 = longint'(src2);
        s1 = longint'($signed(src1));
        s2 = longint'($signed(src2));
        a  = (sign == 1'b1) ? s1 : u1;
        b  = (sign == 1'b1) ? s2 : u2;
        case (opcode)
            ALUOP_ADD : res = (arith == 1'b1) ? a - b : a + b;
            ALUOP_SLT : res = (a < b) ? 1 : 0;
            ALUOP_SL  : res = u1 << shamt;
            ALUOP_SR  : res = (arith == 1'b1) ? s1 >>> shamt : u1 >> shamt;
            ALUOP_XOR : res = u1 ^ u2;
            ALUOP_OR  : res = u1 | u2;
            ALUOP_AND : res = u1 & u2;
            default   : res = u2;
        endcase
        return res[XLEN-1:0];
    endfunction

    // Apply one set of inputs, sample the coverage, and compare o_res with the
    // reference model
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
        cov.sample();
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
        logic [ALUOP_WIDTH-1:0] opcode;
        logic                   arith;
        alu_txn                 txn;

        // Phase 1: random inputs, drawn with $urandom and $urandom_range
        repeat (NB_TXNS) begin
            do begin
                opcode = ALUOP_WIDTH'($urandom_range(0, 2**ALUOP_WIDTH - 1));
                arith  = 1'($urandom_range(0, 1));
            end while (opcode == ALUOP_SLT && arith == 1'b0);   // draw again an illegal pair
            check(opcode, arith, 1'($urandom_range(0, 1)), SHAMT_WIDTH'($urandom_range(0, XLEN-1)),
                  XLEN'($urandom()), XLEN'($urandom()));
        end
        $display("Phase 1 ($urandom):       functional coverage %6.2f %%", cov.get_coverage());

        // Phase 2: constrained random transactions
        txn = new();
        repeat (NB_TXNS) begin
            if (txn.randomize() == 0) $fatal(1, "randomize() failed");
            check(txn.opcode, txn.arith, txn.sign, txn.shamt, txn.src1, txn.src2);
        end
        $display("Phase 2 (constrained):    functional coverage %6.2f %%", cov.get_coverage());

        if (errors == 0) $display("TEST PASSED: %0d transactions checked", checks);
        else             $display("TEST FAILED: %0d error(s)", errors);
        $finish;
    end

endmodule : riscv_alu_tb
