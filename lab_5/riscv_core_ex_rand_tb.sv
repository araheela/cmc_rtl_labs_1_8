`timescale 1ns / 1ps

// Random test of the EX stage against a reference model. The same testbench
// checks the RTL, the netlist, and the netlist with its delays (+define+SDF).
//
// Every cycle follows the timing of the constraints of the synthesis: the
// inputs change INPUT_DELAY after the rising edge, as if they came from the
// ID/EX register, and the outputs are checked OUTPUT_DELAY before the next
// rising edge, when the next stage needs them.

`ifndef PERIOD_NS
  `define PERIOD_NS 10.0
`endif

module riscv_core_ex_rand_tb;

    import riscv_pkg::*;

    localparam real PERIOD       = `PERIOD_NS;
    localparam real INPUT_DELAY  = 0.3;
    localparam real OUTPUT_DELAY = 1.0;

    localparam int NB_TXNS    = 2000;
    localparam int MAX_PRINTS = 10;    // The first errors are printed, the others only counted

    // Corner values of an operand
    localparam logic [XLEN-1:0] ZERO     = '0;
    localparam logic [XLEN-1:0] MAX_POS  = {1'b0, {(XLEN-1){1'b1}}};
    localparam logic [XLEN-1:0] MIN_NEG  = {1'b1, {(XLEN-1){1'b0}}};
    localparam logic [XLEN-1:0] ALL_ONES = '1;

    logic                   i_clk  = 1'b0;
    logic                   i_rstn = 1'b0;

    logic                   i_branch;
    logic                   i_jump;
    logic                   i_mem_read;
    logic                   i_reg_write;
    logic                   i_mem_write;
    logic [REG_WIDTH-1:0]   i_rd_addr;
    logic                   i_arith;
    logic                   i_sign;
    logic [XLEN-1:0]        i_imm;
    logic                   i_alu_src_imm;
    logic [ALUOP_WIDTH-1:0] i_alu_op;
    logic [XLEN-1:0]        i_rs1_data;
    logic [XLEN-1:0]        i_rs2_data;
    logic [XLEN-1:0]        i_pc;
    logic                   i_is_jalr;

    logic [XLEN-1:0]        o_alu_result;
    logic                   o_mem_read;
    logic                   o_reg_write;
    logic                   o_mem_write;
    logic [REG_WIDTH-1:0]   o_rd_addr;
    logic [XLEN-1:0]        o_store_data;
    logic [XLEN-1:0]        o_pc_target;
    logic                   o_pc_transfer;

    int errors = 0;
    int checks = 0;

    riscv_core_ex
        UUT (.i_clk(i_clk), .i_rstn(i_rstn),
             .i_branch(i_branch), .i_jump(i_jump), .i_mem_read(i_mem_read),
             .i_reg_write(i_reg_write), .i_mem_write(i_mem_write), .i_rd_addr(i_rd_addr),
             .i_arith(i_arith), .i_sign(i_sign), .i_imm(i_imm),
             .i_alu_src_imm(i_alu_src_imm), .i_alu_op(i_alu_op),
             .i_rs1_data(i_rs1_data), .i_rs2_data(i_rs2_data),
             .i_pc(i_pc), .i_is_jalr(i_is_jalr),
             .o_alu_result(o_alu_result), .o_mem_read(o_mem_read),
             .o_reg_write(o_reg_write), .o_mem_write(o_mem_write),
             .o_rd_addr(o_rd_addr), .o_store_data(o_store_data),
             .o_pc_target(o_pc_target), .o_pc_transfer(o_pc_transfer));

`ifdef SDF
    
    initial $sdf_annotate("outputs/riscv_core_ex.sdf", UUT, , "sdf.log", "MAXIMUM");
`endif

    always #(PERIOD/2) i_clk = ~i_clk;

    //--------------------------------------------------------------------------
    // Transaction: the inputs of one instruction
    //--------------------------------------------------------------------------
    class ex_txn;
        rand logic                   branch;
        rand logic                   jump;
        rand logic                   mem_read;
        rand logic                   reg_write;
        rand logic                   mem_write;
        rand logic [REG_WIDTH-1:0]   rd_addr;
        rand logic                   arith;
        rand logic                   sign;
        rand logic [XLEN-1:0]        imm;
        rand logic                   alu_src_imm;
        rand logic [ALUOP_WIDTH-1:0] alu_op;
        rand logic [XLEN-1:0]        rs1;
        rand logic [XLEN-1:0]        rs2;
        rand logic [XLEN-1:0]        pc;
        rand logic                   is_jalr;

        constraint c_legal {
            alu_op == ALUOP_SLT -> arith == 1'b1;
        }

        
        constraint c_corners {
            rs1 dist { ZERO := 1, MAX_POS := 1, MIN_NEG := 1, ALL_ONES := 1,
                       [ZERO+1 : MAX_POS-1]     :/ 3,
                       [MIN_NEG+1 : ALL_ONES-1] :/ 3 };
            rs2 dist { ZERO := 1, MAX_POS := 1, MIN_NEG := 1, ALL_ONES := 1,
                       [ZERO+1 : MAX_POS-1]     :/ 3,
                       [MIN_NEG+1 : ALL_ONES-1] :/ 3 };
        }
    endclass : ex_txn

    //--------------------------------------------------------------------------
    // Reference model
    //--------------------------------------------------------------------------
    // Model of the ALU, from lab 4
    function automatic logic [XLEN-1:0] alu_model(input logic [ALUOP_WIDTH-1:0] opcode,
                                                  input logic arith, input logic sign,
                                                  input logic [SHAMT_WIDTH-1:0] shamt,
                                                  input logic [XLEN-1:0] src1,
                                                  input logic [XLEN-1:0] src2);
        longint u1, u2;   // Unsigned values of the operands
        longint s1, s2;   // Signed values of the operands
        longint a, b;     // Operands of ADD and SLT, selected by sign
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

    // Values expected on the outputs of the EX stage
    typedef struct {
        logic [XLEN-1:0] pc_target;
        logic            pc_transfer;
        logic [XLEN-1:0] alu_result;
        logic [XLEN-1:0] store_data;
        logic            mem_read;
        logic            reg_write;
        logic            mem_write;
        logic [4:0]      rd_addr;
    } ex_expected_t;

    // Model of the EX stage: what its outputs must be for the given instruction
    function automatic ex_expected_t ex_model(input ex_txn txn);
        ex_expected_t    exp;
        logic [XLEN-1:0] src2;
        logic [XLEN-1:0] alu;
        if (txn.alu_src_imm == 1'b1) src2 = txn.imm;
        else                         src2 = txn.rs2;
        alu = alu_model(txn.alu_op, txn.arith, txn.sign, src2[SHAMT_WIDTH-1:0], txn.rs1, src2);

        if (txn.is_jalr == 1'b1) exp.pc_target = (txn.imm + txn.rs1) & JUMP_MASK;
        else                     exp.pc_target = (txn.imm + txn.pc)  & JUMP_MASK;

        if (txn.jump == 1'b1)    exp.pc_transfer = 1'b1;
        else if (txn.branch == 1'b1 && alu == '0) exp.pc_transfer = 1'b1;
        else                     exp.pc_transfer = 1'b0;

        if (txn.jump == 1'b1) exp.alu_result = txn.pc + XLEN'(ADDR_INCR);
        else                  exp.alu_result = alu;
        exp.store_data  = txn.rs2;
        exp.mem_read    = txn.mem_read;
        exp.reg_write   = txn.reg_write;
        exp.mem_write   = txn.mem_write;
        exp.rd_addr     = txn.rd_addr;
        return exp;
    endfunction

    // Report one wrong output
    function automatic void report_error(input string name, input logic [XLEN-1:0] got,
                                         input logic [XLEN-1:0] expected);
        if (errors < MAX_PRINTS)
            $error("%s = %h, expected %h (op = %0d, arith = %b, rs1 = %h, rs2 = %h, imm = %h)",
                   name, got, expected, i_alu_op, i_arith, i_rs1_data, i_rs2_data, i_imm);
        errors++;
    endfunction

    task automatic drive(input ex_txn txn);
        i_branch      = txn.branch;
        i_jump        = txn.jump;
        i_mem_read    = txn.mem_read;
        i_reg_write   = txn.reg_write;
        i_mem_write   = txn.mem_write;
        i_rd_addr     = txn.rd_addr;
        i_arith       = txn.arith;
        i_sign        = txn.sign;
        i_imm         = txn.imm;
        i_alu_src_imm = txn.alu_src_imm;
        i_alu_op      = txn.alu_op;
        i_rs1_data    = txn.rs1;
        i_rs2_data    = txn.rs2;
        i_pc          = txn.pc;
        i_is_jalr     = txn.is_jalr;
    endtask

    // Combinational outputs against the current instruction (now), EX/ME
    // register against the previous one (prev)
    task automatic check(input ex_expected_t now, input ex_expected_t prev);
        checks++;
        if (o_pc_target   !== now.pc_target)   report_error("o_pc_target",   o_pc_target,   now.pc_target);
        if (o_pc_transfer !== now.pc_transfer) report_error("o_pc_transfer", XLEN'(o_pc_transfer), XLEN'(now.pc_transfer));
        if (o_alu_result  !== prev.alu_result) report_error("o_alu_result",  o_alu_result,  prev.alu_result);
        if (o_store_data  !== prev.store_data) report_error("o_store_data",  o_store_data,  prev.store_data);
        if (o_mem_read    !== prev.mem_read)   report_error("o_mem_read",    XLEN'(o_mem_read),  XLEN'(prev.mem_read));
        if (o_reg_write   !== prev.reg_write)  report_error("o_reg_write",   XLEN'(o_reg_write), XLEN'(prev.reg_write));
        if (o_mem_write   !== prev.mem_write)  report_error("o_mem_write",   XLEN'(o_mem_write), XLEN'(prev.mem_write));
        if (o_rd_addr     !== prev.rd_addr)    report_error("o_rd_addr",     XLEN'(o_rd_addr),   XLEN'(prev.rd_addr));
    endtask

    initial begin
        ex_txn        txn;
        ex_expected_t now;
        ex_expected_t prev;

        prev = '{default: '0};    // The reset clears the EX/ME register
        txn = new();
        repeat (2) @(posedge i_clk);
        repeat (NB_TXNS) begin
            @(posedge i_clk);
            #(INPUT_DELAY);
            i_rstn = 1'b1;
            if (txn.randomize() == 0) $fatal(1, "randomize() failed");
            drive(txn);
            now = ex_model(txn);
            #(PERIOD - INPUT_DELAY - OUTPUT_DELAY);
            check(now, prev);
            prev = now;
        end

        if (errors == 0) $display("TEST PASSED: %0d transactions checked", checks);
        else             $display("TEST FAILED: %0d error(s) in %0d transactions", errors, checks);
        $finish;
    end

endmodule : riscv_core_ex_rand_tb
