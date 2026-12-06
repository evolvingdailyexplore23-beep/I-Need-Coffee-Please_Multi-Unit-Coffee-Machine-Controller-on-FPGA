`timescale 1ns / 1ps
// ============================================================================
// Module : coffee_top
// Description:
//   System integration: input synchronization and edge detection, three
//   coffee_machine instances, the shared ice dispenser arbiter, and the
//   LED / seven-segment output selection.
// ============================================================================
module coffee_top #(
    parameter integer half_second_cycles = 50000000,
    parameter integer flash_half_cycles = 25000000,
    parameter integer scan_cycles = 25000,
    parameter seg_activelow = 0,
    parameter digit_activelow = 0
)(
    input wire clk, reset,
    input wire [2:0] dip,
    input wire [3:0] switch,
    input wire [4:0] btn_edge,

    output wire [3:0] enable_left, enable_right,
    output wire [6:0]seg_left, seg_right,
    output wire [15:0] led
);
    reg [2:0] dip_meta, dip_sync, dip_old;
    reg [3:0] sw_meta, sw_sync, sw_old;
    always @(posedge clk or negedge reset) begin
        if (!reset) begin
            dip_meta <= 0; dip_sync <= 0; dip_old <= 0;
            sw_meta <= 0; sw_sync <= 0; sw_old <= 0;
        end else begin
            dip_meta <= dip; dip_sync <= dip_meta; dip_old <= dip_sync;
            sw_meta <= switch; sw_sync <= sw_meta; sw_old <= sw_sync;
        end
    end

    wire [2:0] dip_up   = dip_sync & ~dip_old;
    wire [2:0] dip_down = ~dip_sync & dip_old;

    // Ice_filled Debounce
    localparam integer ICE_DEBOUNCE_CYCLES = 2_000_000;
    reg ice_stable;
    reg ice_old;
    reg [31:0] ice_debounce_count;

    always @(posedge clk or negedge reset) begin
        if (!reset) begin
            ice_stable <= 0;
            ice_old <= 0;
            ice_debounce_count <= 0;
        end else begin
            ice_old <= ice_stable;

            if (sw_sync[3] == ice_stable) begin
                ice_debounce_count <= 0;
            end else if (ice_debounce_count == ICE_DEBOUNCE_CYCLES - 1) begin
                ice_stable <= sw_sync[3];
                ice_debounce_count <= 0;
            end else begin
                ice_debounce_count <= ice_debounce_count + 1;
            end
        end
    end

    // Up / down edge events of the debounced ice switch
    wire ice_up   = ice_stable & ~ice_old;
    wire ice_down = ~ice_stable & ice_old;

    wire sel1 = (sw_sync[2:0] == 3'b001);
    wire sel2 = (sw_sync[2:0] == 3'b010);
    wire sel3 = (sw_sync[2:0] == 3'b100);
    wire selection_valid = sel1 | sel2 | sel3;

    wire tick_move, flash;
    coffee_timing #(
        .move_cycles(half_second_cycles),
        .flash_half_cycles(flash_half_cycles)
    ) timing (
        .clk(clk), .reset(reset), .tick_move(tick_move), .flash(flash)
    );

    wire [2:0] state1, state2, state3;
    wire [3:0] combo1, combo2, combo3;
    wire [3:0] price1, price2, price3, money1, money2, money3;
    wire [3:0] water1, water2, water3, coffee1, coffee2, coffee3;
    wire [3:0] milk1, milk2, milk3, progress1, progress2, progress3;
    wire [2:0] request, ice_filled, brew_done;

    coffee_machine #(.step_cycles(half_second_cycles))
    machine1 (
        .clk(clk), .reset(reset), .selected(sel1), .btn(btn_edge),
        .dip_level(dip_sync), .dip_up(dip_up), .dip_down(dip_down),
        .ice_filled(ice_filled[0]), .ice_request(request[0]), .brew_done(brew_done[0]),
        .state(state1), .combo(combo1), .price(price1), .money(money1),
        .water(water1), .coffee(coffee1), .milk(milk1), .progress(progress1)
    );
    coffee_machine #(.step_cycles(half_second_cycles))
    machine2 (
        .clk(clk), .reset(reset), .selected(sel2), .btn(btn_edge),
        .dip_level(dip_sync), .dip_up(dip_up), .dip_down(dip_down),
        .ice_filled(ice_filled[1]), .ice_request(request[1]), .brew_done(brew_done[1]),
        .state(state2), .combo(combo2), .price(price2), .money(money2),
        .water(water2), .coffee(coffee2), .milk(milk2), .progress(progress2)
    );
    coffee_machine #(.step_cycles(half_second_cycles))
    machine3 (
        .clk(clk), .reset(reset), .selected(sel3), .btn(btn_edge),
        .dip_level(dip_sync), .dip_up(dip_up), .dip_down(dip_down),
        .ice_filled(ice_filled[2]), .ice_request(request[2]), .brew_done(brew_done[2]),
        .state(state3), .combo(combo3), .price(price3), .money(money3),
        .water(water3), .coffee(coffee3), .milk(milk3), .progress(progress3)
    );

    wire [5:0] ice_led;

    shared_ice_dispenser ice_controller (
        .clk(clk), .reset(reset),
        .tick_move(tick_move), .flash(flash),
        .request(request), .brew_done(brew_done),
        .ice_up(ice_up), .ice_down(ice_down),
        .ice_filled(ice_filled), .ice_led(ice_led)
    );

    assign led[15:10] = ice_led;

    reg [1:0] last_machine;
    always @(posedge clk or negedge reset) begin
        if (!reset) last_machine <= 1;
        else if (sel1) last_machine <= 1;
        else if (sel2) last_machine <= 2;
        else if (sel3) last_machine <= 3;
    end
    wire [3:0] shown_progress = sel1 ? progress1 : sel2 ? progress2 :
                                sel3 ? progress3 :
                                last_machine == 1 ? progress1 :
                                last_machine == 2 ? progress2 : progress3;
    assign led[9:0] = 10'b1111111111 >> (10 - shown_progress);

    // Eight display digits, in order A B C D E F G H
    reg [31:0] digits;
    always @(*) begin
        digits = 32'h00000000;
        if (sel1)
            digits = {4'd1, 1'b0, state1, price1, money1, water1, coffee1, milk1, combo1};
        else if (sel2)
            digits = {4'd2, 1'b0, state2, price2, money2, water2, coffee2, milk2, combo2};
        else if (sel3)
            digits = {4'd3, 1'b0, state3, price3, money3, water3, coffee3, milk3, combo3};
    end
    coffee_display #(
        .scan_cycles(scan_cycles), .seg_activelow(seg_activelow),
        .digit_activelow(digit_activelow)
    )
    display_controller (
        .clk(clk), .reset(reset), .digits(digits), .valid(selection_valid),
        .enable_left(enable_left), .enable_right(enable_right),
        .seg_left(seg_left), .seg_right(seg_right)
    );
endmodule
