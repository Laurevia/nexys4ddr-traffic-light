`timescale 1ns/1ps

module plus_digits (
    input wire clk, reset_n, edit_b,
    input wire [2:0] mode,
    input wire [5:0] time_a, time_b, special_time,
    input wire [6:0] cars_a, cars_b,
    output reg [7:0] an,
    output reg [6:0] seg,
    output reg dp
);
    `include "modes.vh"
    reg [17:0] scan;
    wire [2:0] digit = scan[17:15];
    reg [6:0] value;
    reg [3:0] symbol;
    always @(posedge clk) begin
        if (!reset_n) scan <= 0;
        else scan <= scan + 1'b1;
    end
    always @* begin
        an = (reset_n && scan[14:0] != 0) ? ~(8'b1 << digit) : 8'hff;
        dp = !((mode == SETUP || mode == SAVED) && digit == (edit_b ? 0 : 6));
        case (digit[2:1])
            3: value = time_a;
            2: value = cars_a;
            1: value = cars_b;
            default: value = time_b;
        endcase
        symbol = digit[0] ? value / 10 : value % 10;
        if (mode == STOP) symbol = 10;
        else if (mode == CLEAR || mode == WALK) begin
            case (digit)
                4: symbol = special_time / 10;
                3: symbol = special_time % 10;
                5, 2: symbol = 11;
                default: symbol = 10;
            endcase
        end else if (mode != SMART && digit >= 2 && digit <= 5) symbol = 11;
        case (symbol)
            0: seg = 7'h40;
            1: seg = 7'h79;
            2: seg = 7'h24;
            3: seg = 7'h30;
            4: seg = 7'h19;
            5: seg = 7'h12;
            6: seg = 7'h02;
            7: seg = 7'h78;
            8: seg = 7'h00;
            9: seg = 7'h10;
            10: seg = 7'h3f;
            default: seg = 7'h7f;
        endcase
    end
endmodule
