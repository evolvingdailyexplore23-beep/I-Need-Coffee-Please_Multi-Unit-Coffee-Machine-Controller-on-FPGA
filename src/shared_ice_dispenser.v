`timescale 1ns / 1ps
// ============================================================================
// Module : shared_ice_dispenser
// Description:
//   Arbiter and controller for the single ice dispenser shared by the three
//   machines. Pending requests are kept in a queue; when the dispenser is
//   free it serves the machine closest to its current position (ties go to
//   the earlier request), moves one LED per tick_move, waits for the user
//   to toggle the ice switch up then down, and stays locked to that machine
//   until its drink is finished.
// ============================================================================
module shared_ice_dispenser (
    input wire clk,
    input wire reset,              // active-low asynchronous reset
    input wire tick_move,          // one-cycle pulse: move one step
    input wire flash,              // 2 Hz blink signal for the LEDs

    input wire [2:0] request,      // ice request from each machine
    input wire [2:0] brew_done,    // drink-finished pulse from each machine

    input wire ice_up,             // debounced ice switch: rising edge
    input wire ice_down,           // debounced ice switch: falling edge

    output reg [2:0] ice_filled,   // one-cycle "ice filled" pulse to each machine
    output reg [5:0] ice_led
);

    // ========================================================
    // 1. Machine positions on led[15:10]
    // ========================================================

    function [2:0] coordinate;
        input [1:0] id;
        begin
            case (id)
                2'd1: coordinate = 3'd0;
                2'd2: coordinate = 3'd3;
                2'd3: coordinate = 3'd5;
                default: coordinate = 3'd5;
            endcase
        end
    endfunction

    function integer distance;
        input [2:0] a;
        input [2:0] b;
        begin
            if (a >= b)
                distance = a - b;
            else
                distance = b - a;
        end
    endfunction

    // ========================================================
    // 2. Dispenser state and waiting queue
    // ========================================================

    reg [2:0] position;

    // owner: 0 = not serving any machine, 1-3 = machine currently locked
    reg [1:0] owner;

    reg fill_armed;                // rising edge of the ice switch seen after arrival
    reg filled;                    // current owner has received its ice
    reg [1:0] queue [0:2];
    reg [1:0] queue_next [0:2];

    reg [1:0] queue_count;         // 0-3 pending requests
    reg [1:0] chosen;

    integer next_count;
    integer best;
    integer best_distance;
    integer i;
    integer j;
    integer d;

    reg found;
    // ========================================================
    // 3. Combinational logic:
    //    serve the closest machine first; on equal distance, keep
    //    queue order. New requests arriving in the same clock are
    //    enqueued in order Machine 1, 2, 3.
    // ========================================================

    always @(*) begin
        // Default values for every combinational output, to avoid latches.
        for (i = 0; i < 3; i = i + 1)
            queue_next[i] = 2'd0;

        next_count = 0;
        chosen = 2'd0;

        best = -1;
        best_distance = 99;

        found = 1'b0;
        d = 0;

        // Keep requests that are still active, preserving their order.
        for (i = 0; i < 3; i = i + 1) begin
            if (i < queue_count && queue[i] != 0) begin
                if (request[queue[i] - 1] &&
                    queue[i] != owner) begin

                    queue_next[next_count] = queue[i];
                    next_count = next_count + 1;
                end
            end
        end

        // Append new requests to the queue without duplicates.
        for (i = 1; i <= 3; i = i + 1) begin
            found = 1'b0;

            for (j = 0; j < 3; j = j + 1) begin
                if (j < next_count && queue_next[j] == i)
                    found = 1'b1;
            end

            if (request[i - 1] &&
                owner != i &&
                !found &&
                next_count < 3) begin

                queue_next[next_count] = i;
                next_count = next_count + 1;
            end
        end

        // Pick a new machine to serve only when the dispenser is free.
        if (owner == 0 && next_count != 0) begin
            for (i = 0; i < 3; i = i + 1) begin
                if (i < next_count) begin
                    d = distance(
                        position,
                        coordinate(queue_next[i])
                    );

                    // Strict "<" keeps the earlier candidate on a tie.
                    if (d < best_distance) begin
                        best = i;
                        best_distance = d;
                    end
                end
            end

            if (best >= 0) begin
                chosen = queue_next[best];

                // Hand the chosen machine to owner and remove it from
                // the queue; the remaining entries shift forward.
                for (i = 0; i < 2; i = i + 1) begin
                    if (i >= best)
                        queue_next[i] = queue_next[i + 1];
                end

                queue_next[2] = 2'd0;
                next_count = next_count - 1;
            end
        end
    end

    // ========================================================
    // 4. Sequential logic: lock, move and fill
    // ========================================================
    always @(posedge clk or negedge reset) begin
        if (!reset) begin
            position <= 3'd5;
            owner <= 2'd0;

            fill_armed <= 1'b0;
            filled <= 1'b0;
            ice_filled <= 3'b000;

            queue_count <= 2'd0;
            queue[0] <= 2'd0;
            queue[1] <= 2'd0;
            queue[2] <= 2'd0;
        end else begin
            // The "ice filled" pulse lasts exactly one clock.
            ice_filled <= 3'b000;

            queue_count <= next_count;
            queue[0] <= queue_next[0];
            queue[1] <= queue_next[1];
            queue[2] <= queue_next[2];

            if (owner == 0) begin
                // Free: lock onto the chosen machine.
                if (chosen != 0) begin
                    owner <= chosen;
                    fill_armed <= 1'b0;
                    filled <= 1'b0;
                end
            end else if (brew_done[owner - 1]) begin
                // Release the lock only after the owner's drink is finished.
                owner <= 2'd0;
                fill_armed <= 1'b0;
                filled <= 1'b0;
            end else if (position != coordinate(owner)) begin
                // Not there yet: move one LED on each tick_move.
                // Ice switch operations are ignored while moving.
                if (tick_move) begin
                    if (position < coordinate(owner))
                        position <= position + 3'd1;
                    else
                        position <= position - 3'd1;
                end
            end else if (!filled) begin
                // Arrived, ice not filled yet.

                // A rising edge only starts the fill; it does not finish it.
                if (ice_up)
                    fill_armed <= 1'b1;

                // Only a falling edge after a rising edge completes the
                // fill and notifies the owning machine.
                if (ice_down && fill_armed) begin
                    ice_filled[owner - 1] <= 1'b1;
                    fill_armed <= 1'b0;
                    filled <= 1'b1;
                end
            end
        end
    end

    // ========================================================
    // 5. Dispenser LED output
    // ========================================================
    always @(*) begin
        ice_led = 6'b000000;

        if (request[0])             // requesting machines blink at their position
            ice_led[0] = flash;

        if (request[1])
            ice_led[3] = flash;

        if (request[2])
            ice_led[5] = flash;

        ice_led[position] = 1'b1;     // dispenser position is solid on (overrides blinking)
    end

endmodule
