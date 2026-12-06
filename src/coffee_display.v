`timescale 1ns / 1ps
// ============================================================================
// Module : coffee_display
// Description:
//   Time-multiplexed driver for two 4-digit seven-segment displays.
//   digits[31:16] go to the left display (A-D), digits[15:0] to the right
//   display (E-H). When valid = 0, every digit shows 0.
// ============================================================================
module coffee_display #(
    parameter integer scan_cycles = 25000,
    parameter seg_activelow = 0,
    parameter digit_activelow = 0
)(
    input wire clk, reset,
    input wire [31:0] digits,
    input wire valid,
    output wire [3:0] enable_left, enable_right,
    output wire [6:0] seg_left, seg_right
);
    reg [31:0] scan_count;
    reg [1:0] scan;
    reg [3:0] left_digit, right_digit;
    always @(posedge clk or negedge reset) begin
        if (!reset) begin
        scan_count <= 0; scan <= 0;
        end else if (scan_count == scan_cycles - 1) begin
            scan_count <= 0; scan <= scan + 2'd1;
        end else scan_count <= scan_count + 1;
    end
    always @(*) begin
        left_digit = 0; right_digit = 0;
        if (valid) begin
            case (scan)
                0: begin left_digit = digits[31:28]; right_digit = digits[15:12]; end
                1: begin left_digit = digits[27:24]; right_digit = digits[11:8]; end
                2: begin left_digit = digits[23:20]; right_digit = digits[7:4]; end
                3: begin left_digit = digits[19:16]; right_digit = digits[3:0]; end
            endcase
        end
    end

    wire [3:0] one_digit = 4'b0001 << scan;
    assign enable_left  = digit_activelow ? ~one_digit : one_digit;
    assign enable_right = digit_activelow ? ~one_digit : one_digit;
    coffee_hex7 #(.ACTIVE_LOW(seg_activelow)) decode_left (
        .value(left_digit), .segments(seg_left)
    );
    coffee_hex7 #(.ACTIVE_LOW(seg_activelow)) decode_right (
        .value(right_digit), .segments(seg_right)
    );
endmodule
