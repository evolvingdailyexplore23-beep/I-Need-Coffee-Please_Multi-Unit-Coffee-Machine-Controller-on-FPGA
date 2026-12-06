`timescale 1ns / 1ps
// ============================================================================
// Testbench : tb_coffee_top
// Description:
//   System-level, self-checking testbench for coffee_top.
//   Timing parameters are shrunk (one "0.5 s" step = STEP cycles) so the
//   whole flow simulates in a few microseconds. Buttons are driven as
//   one-cycle btn_edge pulses (coffee_btn is bypassed).
//
//   Covered:
//     1. Reset values
//     2. Seven-segment content (valid / invalid machine selection)
//     3. Selection and payment rules (under-, over- and exact payment)
//     4. Independent machines, progress bar and 2 Hz progress rate
//     5. Out of ingredients, DIP refill rules
//     6. Iced drink served by the shared ice dispenser, lock and release
// ============================================================================
module tb_coffee_top;
    localparam integer STEP       = 10;  // cycles per "0.5 s" step in simulation
    localparam integer CLK_PERIOD = 10;  // 100 MHz

    localparam integer S0 = 0, S1 = 1, S2 = 2, S3 = 3, S4 = 4;

    reg clk = 0, reset = 0;
    reg [2:0] dip = 0;
    reg [3:0] switch = 0;
    reg [4:0] btn_edge = 0;
    wire [3:0] enable_left, enable_right;
    wire [6:0] seg_left, seg_right;
    wire [15:0] led;

    coffee_top #(
        .half_second_cycles(STEP),
        .flash_half_cycles(STEP / 2),
        .scan_cycles(4)
    ) dut (
        .clk(clk), .reset(reset), .dip(dip), .switch(switch), .btn_edge(btn_edge),
        .enable_left(enable_left), .enable_right(enable_right),
        .seg_left(seg_left), .seg_right(seg_right), .led(led)
    );

    always #(CLK_PERIOD / 2) clk = ~clk;

    // ------------------------------------------------------------------
    // Helpers
    // ------------------------------------------------------------------
    integer errors = 0;
    integer checks = 0;
    time t_a, t_b;

    task check(input cond, input [8*80-1:0] msg);
        begin
            checks = checks + 1;
            if (cond !== 1'b1) begin
                errors = errors + 1;
                $display("[FAIL] %0t ns  %0s", $time, msg);
            end else
                $display("[PASS] %0s", msg);
        end
    endtask

    // One-cycle button pulse, driven on the falling edge to avoid races.
    task press(input integer k);
        begin
            @(negedge clk) btn_edge = 5'b00001 << k;
            @(negedge clk) btn_edge = 5'b00000;
        end
    endtask

    task press_n(input integer k, input integer n);
        integer m;
        begin
            for (m = 0; m < n; m = m + 1) press(k);
        end
    endtask

    // Change switch[3:0] and wait for the 2-FF synchronizer.
    task select_machine(input [3:0] sw);
        begin
            @(negedge clk) switch = sw;
            repeat (3) @(negedge clk);
        end
    endtask

    // Full order on the selected machine: start, choose combo, pay, confirm.
    task order(input [3:0] combo_id, input [3:0] pay);
        begin
            press(S2);              // IDLE -> SELECTION (combo resets to 0)
            press_n(S0, combo_id);
            press(S2);              // SELECTION -> PAYMENT
            press_n(S4, pay);
            press(S2);              // confirm payment
        end
    endtask

    // ------------------------------------------------------------------
    // Test sequence
    // ------------------------------------------------------------------
    initial begin
        $dumpfile("tb_coffee_top.vcd");
        $dumpvars(0, tb_coffee_top);

        // ---------- 1. Reset ----------
        repeat (5) @(negedge clk);
        reset = 1;
        @(negedge clk);
        check(dut.state1 == 3'd1 && dut.state2 == 3'd1 && dut.state3 == 3'd1,
              "reset: all machines IDLE");
        check(dut.water1 == 4'hF && dut.coffee1 == 4'hF && dut.milk1 == 4'hF,
              "reset: machine 1 tanks full (1500 ml)");
        check(led[15:10] == 6'b100000, "reset: dispenser parked at machine 3");
        check(led[9:0] == 10'd0, "reset: progress bar off");

        // ---------- 2. Display ----------
        check(dut.digits == 32'h0, "invalid switch pattern: all digits 0");
        select_machine(4'b0001);
        check(dut.digits == 32'h1100FFF0, "M1 selected: display = 1 1 0 0 F F F 0");
        wait (dut.display_controller.scan == 2'd0);
        #1;
        check(enable_left == 4'b0001 && seg_left == 7'b0000110 && seg_right == 7'b1110001,
              "7-seg: digit A shows 1, digit E shows F");

        // ---------- 3. Hot latte L on machine 1 ----------
        press(S2);
        check(dut.state1 == 3'd2, "S2 in IDLE -> SELECTION");
        press_n(S0, 13);
        check(dut.combo1 == 4'hd && dut.price1 == 4'd4, "S0 x13 -> combo d (latte L hot), price 4");
        press(S3);
        check(dut.combo1 == 4'hc && dut.price1 == 4'd3, "S3 -> combo c, price 3");
        press(S0);
        press(S2);
        check(dut.state1 == 3'd3 && dut.money1 == 4'd0, "S2 in SELECTION -> PAYMENT");
        press(S2);
        check(dut.state1 == 3'd3, "pay 0 of 4: stays in PAYMENT");
        press_n(S4, 5);
        press(S2);
        check(dut.state1 == 3'd3 && dut.money1 == 4'd5, "pay 5 of 4 (overpay): stays in PAYMENT");
        press(S1);
        press(S2);
        check(dut.state1 == 3'd4, "exact payment -> PROCESSING");
        check(dut.water1 == 4'hF && dut.coffee1 == 4'hD && dut.milk1 == 4'hD,
              "latte L uses 200 ml coffee + 200 ml milk");
        check(dut.digits == 32'h1444FDDD, "display while brewing = 1 4 4 4 F D D D");

        // ---------- 4. Independent machines and progress bar ----------
        select_machine(4'b0010);
        press(S2);
        check(dut.state2 == 3'd2 && dut.state1 == 3'd4, "buttons only affect the selected machine");
        check(led[9:0] == 10'd0, "progress bar follows the selected machine (M2)");
        select_machine(4'b0001);
        wait (dut.progress1 == 4'd5);
        t_a = $time;
        #1;
        check(led[9:0] == 10'b0000011111, "progress 5 -> 5 LEDs on");
        wait (dut.progress1 == 4'd6);
        t_b = $time;
        check(t_b - t_a == STEP * CLK_PERIOD, "progress advances once every STEP cycles");
        wait (dut.brew_done[0] == 1'b1);
        #1;
        check(dut.state1 == 3'd1 && dut.progress1 == 4'd0, "progress 10 -> brew_done, back to IDLE");

        // ---------- 5. Out of ingredients and refill ----------
        // Water L (combo 1, free) uses 4 units: 15 -> 11 -> 7 -> 3
        repeat (3) begin
            order(4'd1, 4'd0);
            wait (dut.state1 == 3'd1);
        end
        check(dut.water1 == 4'd3, "three large waters: 1500 -> 300 ml");
        order(4'd1, 4'd0);
        check(dut.state1 == 3'd5 && dut.water1 == 4'd3,
              "not enough water -> OUT_OF_INGREDIENTS, nothing used");
        check(dut.request[0] == 1'b0, "hot drink does not request ice");

        // Toggle while another machine is selected: must be ignored
        select_machine(4'b0010);
        @(negedge clk) dip = 3'b001;
        repeat (4) @(negedge clk);
        @(negedge clk) dip = 3'b000;
        repeat (4) @(negedge clk);
        select_machine(4'b0001);
        check(dut.water1 == 4'd3 && dut.state1 == 3'd5, "DIP toggle while M1 not selected is ignored");

        // Up alone: no refill, no brewing
        @(negedge clk) dip = 3'b001;
        repeat (10) @(negedge clk);
        check(dut.water1 == 4'd3 && dut.state1 == 3'd5, "DIP up alone does not refill");

        // Up then down: refill to 15, then brewing resumes automatically
        @(negedge clk) dip = 3'b000;
        wait (dut.state1 == 3'd4);
        #1;
        check(dut.water1 == 4'd11, "DIP up->down refills to 1500 ml, then brewing starts");
        wait (dut.state1 == 3'd1);

        // ---------- 6. Iced drink with the shared dispenser ----------
        order(4'd2, 4'd0);   // iced water M: price 0, 200 ml water + ice
        check(dut.state1 == 3'd5 && dut.request[0] == 1'b1,
              "iced drink -> OUT_OF_INGREDIENTS, requests ice");
        wait (dut.ice_controller.position == 3'd0);
        #1;
        check(led[10] == 1'b1 && led[15] == 1'b0, "dispenser moved to machine 1 (led[10] solid)");

        // ICE_DEBOUNCE_CYCLES is a 2,000,000-cycle localparam, too slow to
        // simulate here, so the debounced ice-switch level is forced directly.
        @(negedge clk) force dut.ice_stable = 1'b1;   // switch[3] up
        repeat (3) @(negedge clk);
        force dut.ice_stable = 1'b0;                  // switch[3] down
        repeat (3) @(negedge clk);
        release dut.ice_stable;

        wait (dut.state1 == 3'd4);
        #1;
        check(dut.water1 == 4'd9, "ice filled -> brewing starts (water 1100 -> 900 ml)");
        check(dut.ice_controller.owner == 2'd1, "dispenser stays locked while machine 1 brews");
        wait (dut.state1 == 3'd1);
        @(posedge clk);
        #1;
        check(dut.ice_controller.owner == 2'd0, "dispenser released after brew_done");

        // ---------- Summary ----------
        if (errors == 0)
            $display("\n==== ALL %0d CHECKS PASSED ====", checks);
        else
            $display("\n==== %0d OF %0d CHECKS FAILED ====", errors, checks);
        $finish;
    end

    // Watchdog: stop if any wait() never completes
    initial begin
        #200000;
        $display("[FAIL] timeout");
        $finish;
    end
endmodule
