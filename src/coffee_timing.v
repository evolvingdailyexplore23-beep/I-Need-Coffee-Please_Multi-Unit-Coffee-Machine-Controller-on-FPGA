`timescale 1ns / 1ps
// ============================================================================
// Module : coffee_timing
// Description:
//   Shared timing pulses: tick_move (one-cycle pulse every move_cycles,
//   2 Hz at 100 MHz) for dispenser movement, and a 2 Hz square wave
//   (flash) for blinking LEDs.
// ============================================================================
module coffee_timing #(
    parameter integer move_cycles = 50000000,
    parameter integer flash_half_cycles = 25000000
)(
    input wire clk, reset,
    output wire tick_move,
    output reg flash
);
    reg [31:0] move_count, flash_count;
    assign tick_move = (move_count == move_cycles - 1);

    always @(posedge clk or negedge reset) begin
        if (!reset) begin
            move_count <= 0; flash_count <= 0; flash <= 0;
        end else begin
            if (tick_move) move_count <= 0;
            else move_count <= move_count + 1;
            if (flash_count == flash_half_cycles - 1) begin
                flash_count <= 0;
                flash <= ~flash;
            end else flash_count <= flash_count + 1;
        end
    end
endmodule
