`timescale 1ns / 1ps
// ============================================================================
// Module : coffee_recipe
// Description:
//   Combinational lookup table: drink combo ID -> price, ingredient amounts
//   (1 unit = 100 ml) and whether ice is needed.
// ============================================================================
module coffee_recipe(
    input wire [3:0] combo,
    output reg [3:0] price,
    output reg [3:0] need_water, need_coffee, need_milk,
    output wire iced
);
    // combo bit[0]:   0 = M, 1 = L;  bit[1]: 0 = hot, 1 = iced.
    // combo bit[3:2]: 00 = water, 01 = milk, 10 = americano, 11 = latte.
    assign iced = combo[1];
    always @(*) begin
        price = 0; need_water = 0; need_coffee = 0; need_milk = 0;
        case (combo[3:2])
            2'b00: begin
                price = 0;
                need_water = combo[0] ? 4 : 2;
            end
            2'b01: begin
                price = combo[0] ? 2 : 1;
                need_milk = combo[0] ? 4 : 2;
            end
            2'b10: begin
                price = combo[0] ? 3 : 2;
                need_water = combo[0] ? 2 : 1;
                need_coffee = combo[0] ? 2 : 1;
            end
            2'b11: begin
                price = combo[0] ? 4 : 3;
                need_coffee = combo[0] ? 2 : 1;
                need_milk = combo[0] ? 2 : 1;
            end
        endcase
    end
endmodule
