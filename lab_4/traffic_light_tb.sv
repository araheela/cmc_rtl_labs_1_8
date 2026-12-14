`timescale 1ns / 1ps

module traffic_light_tb;

    // Lights: {red, yellow, green}
    localparam logic [2:0] RED    = 3'b100;
    localparam logic [2:0] GREEN  = 3'b001;

    logic       i_clk   = 1'b0;
    logic       i_rstn  = 1'b0;
    logic       i_car   = 1'b0;
    logic       i_ped   = 1'b0;
    logic [2:0] o_main;
    logic [2:0] o_side;
    logic       o_walk;

    int errors = 0;
    int cycles = 0;

    traffic_light
        UUT (.i_clk(i_clk), .i_rstn(i_rstn), .i_car(i_car), .i_ped(i_ped),
             .o_main(o_main), .o_side(o_side), .o_walk(o_walk));

    always #5ns i_clk = ~i_clk;

    //--------------------------------------------------------------------------
    // Checker: on each cycle, the lights must follow the safety rules
    //--------------------------------------------------------------------------
    always @(negedge i_clk) begin : p_check
        logic [2:0] main_prev;
        logic [2:0] side_prev;
        if (i_rstn == 1'b1) begin
            cycles++;
            // Exactly one lamp on per light
            if (!$onehot(o_main) || !$onehot(o_side)) begin
                $error("cycle %0d: o_main = %b, o_side = %b: one lamp per light",
                       cycles, o_main, o_side);
                errors++;
            end
            // One road at a time
            if (o_main != RED && o_side != RED) begin
                $error("cycle %0d: o_main = %b, o_side = %b: both roads open",
                       cycles, o_main, o_side);
                errors++;
            end
            // The pedestrians walk only when both roads are red
            if (o_walk == 1'b1 && (o_main != RED || o_side != RED)) begin
                $error("cycle %0d: o_walk = 1 with o_main = %b, o_side = %b",
                       cycles, o_main, o_side);
                errors++;
            end
            // A green light turns yellow before red
            if ((main_prev == GREEN && o_main == RED) || (side_prev == GREEN && o_side == RED)) begin
                $error("cycle %0d: a green light turned red without yellow", cycles);
                errors++;
            end
        end
        // After a reset, the lights may change without a yellow light
        main_prev = (i_rstn == 1'b1) ? o_main : RED;
        side_prev = (i_rstn == 1'b1) ? o_side : RED;
    end : p_check

    // Reset the controller during one clock cycle
    task automatic reset_dut();
        i_rstn = 1'b0;
        @(negedge i_clk);
        i_rstn = 1'b1;
    endtask

    // Apply the inputs on the falling edge, and keep them during the given
    // number of clock cycles
    task automatic drive(input logic car, input logic ped, input int nb_cycles);
        i_car = car;
        i_ped = ped;
        repeat (nb_cycles) @(negedge i_clk);
    endtask

    initial begin
        reset_dut();

        // Starting test: a car arrives on the side road
        //     car   ped   cycles
        drive(1'b0, 1'b0, 6);               // Nobody: the main road stays green
        drive(1'b1, 1'b0, 6);               // A car arrives on the side road
        drive(1'b0, 1'b0, 8);               // The car has passed

        // 200 random transactions: random car and pedestrian, held 1 to
        // 10 cycles (FSM, block, expression, and toggle of i_car, i_ped,
        // o_walk, ped_req)
        repeat (200) drive(1'($urandom_range(0, 1)), 1'($urandom_range(0, 1)), $urandom_range(1, 10));

        // A reset while the controller is running: the random inputs never
        // reset it (toggle: falling edge of i_rstn)
        drive(1'b1, 1'b0, 8);
        reset_dut();
        drive(1'b0, 1'b0, 4);

        if (errors == 0) $display("TEST PASSED: %0d cycles checked", cycles);
        else             $display("TEST FAILED: %0d error(s)", errors);
        $finish;
    end

endmodule : traffic_light_tb
