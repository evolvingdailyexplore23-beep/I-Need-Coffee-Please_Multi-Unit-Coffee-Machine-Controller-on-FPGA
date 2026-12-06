`timescale 1ns / 1ps
// ============================================================================
// Testbench : tb_shared_ice_dispenser
// Description:
//   Self-checking unit test for the shared ice dispenser arbiter.
//   tick_move, request, brew_done and the ice switch edges are driven
//   directly, so each rule can be checked in isolation.
//
//   Covered:
//     A. Lock onto a request, move only on tick_move, blinking request LED
//     B. Fill rules: ignored while moving, needs switch up THEN down,
//        one-cycle ice_filled pulse
//     C. Lock: a new request waits until the owner's brew_done
//     D. Nearest-first: a closer later request beats a farther earlier one
//     E. Remaining queued request is served afterwards
// ============================================================================
module tb_shared_ice_dispenser;
    reg clk = 0, reset = 0;
    reg tick_move = 0, flash = 0;
    reg [2:0] request = 0, brew_done = 0;
    reg ice_up = 0, ice_down = 0;
    wire [2:0] ice_filled;
    wire [5:0] ice_led;

    shared_ice_dispenser dut (
        .clk(clk), .reset(reset),
        .tick_move(tick_move), .flash(flash),
        .request(request), .brew_done(brew_done),
        .ice_up(ice_up), .ice_down(ice_down),
        .ice_filled(ice_filled), .ice_led(ice_led)
    );

    always #5 clk = ~clk;

    // Count every cycle in which ice_filled is high (checks pulse width too)
    integer fill_count = 0;
    reg [2:0] last_fill = 0;
    always @(posedge clk)
        if (ice_filled != 3'b000) begin
            fill_count = fill_count + 1;
            last_fill = ice_filled;
        end

    // ------------------------------------------------------------------
    // Helpers
    // ------------------------------------------------------------------
    integer errors = 0;
    integer checks = 0;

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

    task tick(input integer n);
        integer m;
        begin
            for (m = 0; m < n; m = m + 1) begin
                @(negedge clk) tick_move = 1;
                @(negedge clk) tick_move = 0;
            end
        end
    endtask

    task pulse_up;
        begin
            @(negedge clk) ice_up = 1;
            @(negedge clk) ice_up = 0;
        end
    endtask

    task pulse_down;
        begin
            @(negedge clk) ice_down = 1;
            @(negedge clk) ice_down = 0;
        end
    endtask

    task finish_brew(input [2:0] which);
        begin
            @(negedge clk) brew_done = which;
            @(negedge clk) brew_done = 3'b000;
        end
    endtask

    task set_request(input [2:0] r);
        begin
            @(negedge clk) request = r;
        end
    endtask

    // ------------------------------------------------------------------
    // Test sequence
    // ------------------------------------------------------------------
    initial begin
        $dumpfile("tb_shared_ice_dispenser.vcd");
        $dumpvars(0, tb_shared_ice_dispenser);

        repeat (3) @(negedge clk);
        reset = 1;
        @(negedge clk);
        check(dut.position == 3'd5 && dut.owner == 2'd0, "reset: dispenser at machine 3, free");
        check(ice_led == 6'b100000, "reset: only the dispenser LED is on");

        // ---------- A. Single request: lock, blink, move ----------
        set_request(3'b001);
        @(negedge clk);
        check(dut.owner == 2'd1, "free dispenser locks onto machine 1");
        flash = 0; #1;
        check(ice_led == 6'b100000, "request LED off in blink phase 0");
        flash = 1; #1;
        check(ice_led == 6'b100001, "request LED on in blink phase 1");
        flash = 0;
        repeat (5) @(negedge clk);
        check(dut.position == 3'd5, "no movement without tick_move");
        tick(1);
        check(dut.position == 3'd4, "one tick_move -> one step");

        // ---------- B. Fill rules ----------
        pulse_up;
        pulse_down;
        check(fill_count == 0, "ice switch ignored while moving");
        tick(4);
        check(dut.position == 3'd0 && ice_led == 6'b000001, "arrived at machine 1, LED solid");
        pulse_down;
        repeat (2) @(negedge clk);
        check(fill_count == 0, "switch down without up does not fill");
        pulse_up;
        repeat (2) @(negedge clk);
        check(fill_count == 0, "switch up alone does not fill");
        pulse_down;
        repeat (2) @(negedge clk);
        check(fill_count == 1 && last_fill == 3'b001, "up then down -> one-cycle ice_filled to M1");

        // ---------- C. Lock until brew_done ----------
        set_request(3'b100);              // M1 got its ice; M3 now asks
        tick(3);
        check(dut.owner == 2'd1 && dut.position == 3'd0, "locked: M3 waits while M1 brews");
        check(dut.queue_count == 2'd1 && dut.queue[0] == 2'd3, "M3 is queued");
        finish_brew(3'b001);
        @(negedge clk);
        check(dut.owner == 2'd3, "after M1 brew_done, dispenser serves M3");
        tick(5);
        check(dut.position == 3'd5, "moved to machine 3");
        pulse_up;
        pulse_down;
        repeat (2) @(negedge clk);
        check(fill_count == 2 && last_fill == 3'b100, "M3 filled");

        // ---------- D. Nearest-first ----------
        // M1 asks first, M2 later. From position 5: M1 is 5 away, M2 is 2 away.
        set_request(3'b001);
        repeat (2) @(negedge clk);
        set_request(3'b011);
        repeat (2) @(negedge clk);
        check(dut.queue_count == 2'd2 && dut.queue[0] == 2'd1 && dut.queue[1] == 2'd2,
              "queue keeps arrival order: M1, M2");
        flash = 1; #1;
        check(ice_led == 6'b101001, "M1 and M2 blink, dispenser solid at M3");
        flash = 0;
        finish_brew(3'b100);
        @(negedge clk);
        check(dut.owner == 2'd2, "closer M2 served before earlier but farther M1");

        // ---------- E. Remaining request ----------
        tick(2);
        check(dut.position == 3'd3, "moved to machine 2");
        pulse_up;
        pulse_down;
        repeat (2) @(negedge clk);
        check(fill_count == 3 && last_fill == 3'b010, "M2 filled");
        set_request(3'b001);
        finish_brew(3'b010);
        @(negedge clk);
        check(dut.owner == 2'd1, "queued M1 served next");
        tick(3);
        check(dut.position == 3'd0, "moved to machine 1");

        // ---------- Summary ----------
        if (errors == 0)
            $display("\n==== ALL %0d CHECKS PASSED ====", checks);
        else
            $display("\n==== %0d OF %0d CHECKS FAILED ====", errors, checks);
        $finish;
    end

    initial begin
        #100000;
        $display("[FAIL] timeout");
        $finish;
    end
endmodule
