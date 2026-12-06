`timescale 1ns / 1ps
// ============================================================================
// Module : coffee_machine
// Description:
//   Controller for ONE coffee machine (instantiated three times).
//   States: IDLE -> SELECTION -> PAYMENT -> PROCESSING -> IDLE, with
//   OUT_OF_INGREDIANTS entered when liquid ingredients or ice are missing.
//   Keeps its own water / coffee / milk stock (1 unit = 100 ml, full = 15)
//   and brewing progress (0-10, one step every step_cycles).
// ============================================================================
module coffee_machine #(
    parameter integer step_cycles = 50000000
)(
    input wire clk, reset, selected,                  // selected: this machine is the one currently chosen by switch[2:0]
    input wire [4:0] btn,
    input wire [2:0] dip_level, dip_up, dip_down,     // refill DIP switches: current level, 0->1 edge, 1->0 edge
    input wire ice_filled,

    output wire ice_request,
    output reg brew_done,                             // one-cycle pulse when a drink is finished
    output reg [2:0] state,                           // current state
    output reg [3:0] combo, money,                    // selected drink combo ID, inserted amount
    output wire [3:0] price,
    output reg [3:0] water, coffee, milk, progress    // ingredient stock and brewing progress (0-10)
);
    localparam IDLE = 3'd1, SELECTION = 3'd2, PAYMENT = 3'd3,
               PROCESSING = 3'd4, OUT_OF_INGREDIANTS = 3'd5;
    wire [3:0] need_water, need_coffee, need_milk;
    wire iced;
    coffee_recipe recipe (
        .combo(combo),                                // left: coffee_recipe port, right: signal in this module
        .price(price),
        .need_water(need_water),
        .need_coffee(need_coffee),
        .need_milk(need_milk),
        .iced(iced)
    );
    wire enough = (water >= need_water) && (coffee >= need_coffee) && (milk >= need_milk);
    reg ice_ready;            // ice_filled is only a one-cycle pulse; latch it in case liquid refills are still pending
    reg [2:0] refilled;       // which refill DIP switches have been toggled up (waiting for the down edge)
    reg [31:0] brew_count;    // clock cycles counted toward the next progress step

    assign ice_request = (state == OUT_OF_INGREDIANTS) && iced && !ice_ready;     // in OUT_OF_INGREDIANTS, iced drink, ice not yet filled

    always @(posedge clk or negedge reset) begin
        if (!reset) begin
            state <= IDLE; combo <= 0; money <= 0;
            water <= 15; coffee <= 15; milk <= 15;
            progress <= 0; brew_count <= 0; brew_done <= 0;
            ice_ready <= 0; refilled <= 0;
        end else begin
            brew_done <= 0;     // pulse lasts exactly one clock

            case (state)
                IDLE: begin
                    money <= 0; progress <= 0; brew_count <= 0;
                    ice_ready <= 0; refilled <= 0;                  // stock is NOT refilled here; it carries over between drinks
                    if (selected && btn[2]) begin                   // this machine is selected and the confirm button is pressed
                        combo <= 0;
                        state <= SELECTION;
                    end
                end

                SELECTION: begin
                    if (selected) begin
                        if (btn[2]) begin
                            money <= 0;
                            state <= PAYMENT;
                        end else if (btn[0]) combo <= combo + 4'd1;
                        else if (btn[3]) combo <= combo - 4'd1;
                    end
                end

                PAYMENT: begin
                    if (selected) begin
                        if (btn[2]) begin
                            if (money == price) begin
                                if (enough && !iced) begin
                                    water <= water - need_water;
                                    coffee <= coffee - need_coffee;
                                    milk <= milk - need_milk;
                                    progress <= 1; brew_count <= 0;
                                    state <= PROCESSING;
                                end
                                else state <= OUT_OF_INGREDIANTS;
                            end
                        end
                        else if (btn[4] && money < 15) money <= money + 4'd1;
                        else if (btn[1] && money > 0) money <= money - 4'd1;
                    end
                end

                OUT_OF_INGREDIANTS: begin
                    if (ice_filled) ice_ready <= 1;     // remember that the shared dispenser has delivered ice

                    if (!selected) refilled <= 0;      // an up/down toggle only counts if it happens while this machine stays selected
                    else begin
                        refilled <= (refilled | dip_up) & ~dip_down;
                        if (refilled[0] && dip_down[0]) water <= 15;     // switch went up earlier and is now down: refill to full
                        if (refilled[1] && dip_down[1]) coffee <= 15;
                        if (refilled[2] && dip_down[2]) milk <= 15;
                    end

                    if (enough && (!iced || ice_ready) && dip_level == 0 && refilled == 0) begin     // stock sufficient, ice ready if needed, all DIPs down, no half-done toggle
                        water <= water - need_water;
                        coffee <= coffee - need_coffee;
                        milk <= milk - need_milk;
                        progress <= 1; brew_count <= 0;
                        state <= PROCESSING;
                    end
                end

                PROCESSING: begin
                    // Each machine has its own timer, so switching the displayed machine does not affect brewing.
                    if (brew_count == step_cycles - 1) begin
                        brew_count <= 0;
                        if (progress == 10) begin
                            progress <= 0;
                            brew_done <= 1;
                            state <= IDLE;
                        end
                        else progress <= progress + 4'd1;
                    end
                    else brew_count <= brew_count + 1;
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule
