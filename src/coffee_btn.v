`timescale 1ns / 1ps
// ============================================================================
// Module : coffee_btn
// Description:
//   Push-button conditioning. Each button is synchronized (2-FF), debounced,
//   and converted to a one-cycle pulse so that one press triggers exactly
//   one action.
// ============================================================================
module coffee_btn #(parameter integer debounce_cycles = 1000000
)(
    input wire clk, reset,
    input wire [4:0] press_btn,     // 1 = pressed. Invert at the board level if the buttons are active-low.
    output wire [4:0] btn_edge
);
    reg [4:0] sync_buttons1, sync_buttons2;
    reg [4:0] stable, old_stable;
    reg [31:0] count [0:4];
    integer k;
    always @(posedge clk or negedge reset) begin
        if (!reset) begin
            sync_buttons1 <= 0; sync_buttons2 <= 0; stable <= 0; old_stable <= 0;
            for (k = 0; k < 5; k = k + 1) count[k] <= 0;
        end else begin
            sync_buttons1 <= press_btn;
            sync_buttons2 <= sync_buttons1;
            old_stable <= stable;

            for (k = 0; k < 5; k = k + 1) begin
                if (sync_buttons2[k] == stable[k]) count[k] <= 0;
                else if (count[k] == debounce_cycles - 1) begin
                    stable[k] <= sync_buttons2[k]; count[k] <= 0;
                end else
                count[k] <= count[k] + 1;
            end
        end
    end
    assign btn_edge = stable & ~old_stable;

endmodule
