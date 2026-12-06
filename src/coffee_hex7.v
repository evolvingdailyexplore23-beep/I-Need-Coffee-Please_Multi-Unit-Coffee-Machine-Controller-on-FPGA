`timescale 1ns / 1ps
// ============================================================================
// Module : coffee_hex7
// Description:
//   Hexadecimal (0-F) to seven-segment decoder.
// ============================================================================
module coffee_hex7 #(parameter ACTIVE_LOW = 0)(
    input wire [3:0] value,
    output wire [6:0] segments
);
    reg [6:0] lit;
    always @(*) begin
        case (value) // 1 = segment on; bit order is gfedcba.
            4'h0: lit = 7'b0111111; 4'h1: lit = 7'b0000110;
            4'h2: lit = 7'b1011011; 4'h3: lit = 7'b1001111;
            4'h4: lit = 7'b1100110; 4'h5: lit = 7'b1101101;
            4'h6: lit = 7'b1111101; 4'h7: lit = 7'b0000111;
            4'h8: lit = 7'b1111111; 4'h9: lit = 7'b1101111;
            4'ha: lit = 7'b1110111; 4'hb: lit = 7'b1111100;
            4'hc: lit = 7'b0111001; 4'hd: lit = 7'b1011110;
            4'he: lit = 7'b1111001; 4'hf: lit = 7'b1110001;
            default: lit = 7'b0000000;
        endcase
    end
    assign segments = ACTIVE_LOW ? ~lit : lit;
endmodule
