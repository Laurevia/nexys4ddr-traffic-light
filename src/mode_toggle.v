`timescale 1ns/1ps
// All inputs already debounced by panel_inputs. Change screens in vertical blanking.
module mode_toggle(
    input wire clk, reset_n, frame_end, up, setup_mode, sw2,
    output reg city_mode
);
    reg previous, armed;
    always @(posedge clk) begin
        if (!reset_n) begin
            city_mode <= 0;
            previous <= 0;
            armed <= 0;
        end else if (frame_end) begin
            previous <= sw2;
            armed <= 1;
            if ((up && (city_mode || !setup_mode)) || (armed && sw2 != previous))
                city_mode <= ~city_mode;
        end
    end
endmodule
