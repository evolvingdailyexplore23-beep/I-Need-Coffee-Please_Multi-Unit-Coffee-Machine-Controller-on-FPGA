`timescale 1ns / 1ps
// ============================================================================
// Module : coffee_board
// Project: I Need Coffee Please - multi-unit coffee machine controller
// Description:
//   Top-level module for the FPGA board. Debounces the push buttons, passes
//   the board inputs to the coffee-machine system (coffee_top), and drives
//   the seven-segment displays and LEDs.
// ============================================================================
module coffee_board#(
    parameter button_activelow = 0,
    parameter seg_activelow = 0,
    parameter digit_activelow = 0
)(
    input wire clk, reset,
    input wire [2:0] dip,
    input wire [3:0] switch,
    input wire [4:0] press_btn,
    output wire [3:0] enable_left, enable_right,
    output wire [6:0] sevenseg_left, sevenseg_right,
    output wire [15:0] led
);

    wire [4:0] btn_edge;
    coffee_btn btns (
        .clk(clk), .reset(reset), .press_btn(press_btn), .btn_edge(btn_edge)
    );

    coffee_top #(.seg_activelow(seg_activelow), .digit_activelow(digit_activelow))
    top (
        .clk(clk), .reset(reset), .dip(dip), .switch(switch), .btn_edge(btn_edge),
        .enable_left(enable_left), .enable_right(enable_right),
        .sevenseg_left(sevenseg_left), .sevenseg_right(sevenseg_right), .led(led)
    );
endmodule
