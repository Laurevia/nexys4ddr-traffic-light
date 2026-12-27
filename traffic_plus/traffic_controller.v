`timescale 1ns/1ps

module traffic_controller (
    input wire clk, reset_n, frame_end,
    input wire manual, select_b, setup, emergency, adaptive,
    input wire left, right, up, down, center,
    output reg [2:0] mode, lamps_a, lamps_b,
    output reg [5:0] time_a, time_b,
    output reg [6:0] cars_a, cars_b,
    output wire [5:0] next_a, next_b,
    output reg pending, edit_b,
    output wire [5:0] special_time,
    output reg [9:0] walk_frames
);
    `include "modes.vh"
    localparam [2:0] A_GO = 0, A_WARN = 1, B_GO = 2, B_WARN = 3,
                     CROSS_TO_A = 4, CROSS_TO_B = 5;
    localparam [2:0] RUN = 0, FORCE_A = 1, FORCE_B = 2, EDIT = 3, HALT = 4;
    localparam [5:0] YELLOW_TIME = 5, CROSS_TIME = 10;
    reg [2:0] phase, control;
    reg [5:0] remaining, frames, active_b;
    reg [6:0] clearance;
    reg [5:0] fixed_a, fixed_b, draft_a, draft_b;
    reg saved, started;
    wire walking = phase == CROSS_TO_A || phase == CROSS_TO_B;
    wire [2:0] requested_control = manual ? (select_b ? FORCE_B : FORCE_A) : setup ? EDIT : RUN;
    wire [2:0] target = emergency ? HALT : walking ? RUN : requested_control;
    wire running = control == RUN && target == RUN && clearance == 0;
    wire second = frames == 59;
    wire crossing_done = walking && second && remaining == 1;
    wire [2:0] next_control = running && crossing_done ? requested_control : target;
    wire request = pending || center;
    wire new_cycle = second && (phase == CROSS_TO_A || (phase == B_WARN && !request)) && remaining == 1;
    wire [6:0] arrivals_a = (left && cars_a < 99) ? cars_a + 1'b1 : cars_a;
    wire [6:0] arrivals_b = (right && cars_b < 99) ? cars_b + 1'b1 : cars_b;
    function [5:0] allocation;
        input [6:0] demand_a, demand_b;
        begin
            if (demand_a >= demand_b + 7'd3) allocation = 35;
            else if (demand_b >= demand_a + 7'd3) allocation = 15;
            else allocation = 25;
        end
    endfunction
    wire [5:0] final_a = allocation(arrivals_a, arrivals_b);
    assign next_a = adaptive ? allocation(cars_a, cars_b) : fixed_a;
    assign next_b = adaptive ? 6'd50 - next_a : fixed_b;
    assign special_time = clearance != 0 ? (clearance > 60 ? 2 : 1) : remaining;

    function [5:0] adjust;
        input [5:0] value;
        input increase, decrease;
        begin
            if (increase && !decrease && value < 45) adjust = value + 1'b1;
            else if (decrease && !increase && value > 5) adjust = value - 1'b1;
            else adjust = value;
        end
    endfunction

    always @(posedge clk) begin
        if (!reset_n) begin
            started <= 0;
            control <= RUN;
            clearance <= 0;
            fixed_a <= 20;
            fixed_b <= 30;
            draft_a <= 20;
            draft_b <= 30;
            edit_b <= 0;
            saved <= 0;
        end else if (frame_end) begin
            started <= 1;
            if (next_control != control) begin
                control <= next_control;
                clearance <= (next_control == HALT || next_control == EDIT) ? 0 : 120;
                draft_a <= fixed_a;
                draft_b <= fixed_b;
                edit_b <= 0;
                saved <= 0;
            end else if (clearance != 0) begin
                clearance <= clearance - 1'b1;
            end else if (control == EDIT) begin
                if (center) begin
                    fixed_a <= draft_a;
                    fixed_b <= draft_b;
                    saved <= 1;
                end else if (left || right || up || down) begin
                    saved <= 0;
                    if (left || right) edit_b <= right;
                    else if (edit_b) draft_b <= adjust(draft_b, up, down);
                    else draft_a <= adjust(draft_a, up, down);
                end
            end
        end
    end

    always @(posedge clk) begin
        if (!reset_n) begin
            phase <= A_GO;
            remaining <= 20;
            active_b <= 30;
            frames <= 0;
            walk_frames <= 0;
            pending <= 0;
            cars_a <= 0;
            cars_b <= 0;
        end else if (frame_end && running && started) begin
            walk_frames <= walking && !crossing_done ? walk_frames + 1'b1 : 0;
            if (!adaptive || new_cycle) begin
                cars_a <= 0;
                cars_b <= 0;
            end else begin
                cars_a <= arrivals_a;
                cars_b <= arrivals_b;
            end
            if (!walking && center) pending <= 1;
            frames <= second ? 0 : frames + 1'b1;
            if (second) begin
                if (remaining > 1) remaining <= remaining - 1'b1;
                else if (new_cycle) begin
                    phase <= A_GO;
                    remaining <= adaptive ? final_a : fixed_a;
                    active_b <= adaptive ? 6'd50 - final_a : fixed_b;
                end else begin
                    case (phase)
                        A_GO, B_GO: begin
                            phase <= phase == A_GO ? A_WARN : B_WARN;
                            remaining <= YELLOW_TIME;
                        end
                        A_WARN, B_WARN: begin
                            if (request) begin
                                phase <= phase == A_WARN ? CROSS_TO_B : CROSS_TO_A;
                                remaining <= CROSS_TIME;
                                pending <= 0;
                            end else begin
                                phase <= B_GO;
                                remaining <= active_b;
                            end
                        end
                        CROSS_TO_B: begin
                            phase <= B_GO;
                            remaining <= active_b;
                        end
                        default: begin
                            phase <= A_GO;
                            remaining <= 20;
                            active_b <= 30;
                        end
                    endcase
                end
            end
        end
    end

    wire [5:0] wait_time = pending ? CROSS_TIME : 0;
    always @* begin
        lamps_a = RED;
        lamps_b = RED;
        time_a = remaining;
        time_b = remaining;
        mode = adaptive ? SMART : AUTO;
        case (phase)
            A_GO: begin lamps_a = GREEN; time_b = remaining + YELLOW_TIME + wait_time; end
            A_WARN: begin lamps_a = YELLOW; time_b = remaining + wait_time; end
            B_GO: begin lamps_b = GREEN; time_a = remaining + YELLOW_TIME + wait_time; end
            B_WARN: begin lamps_b = YELLOW; time_a = remaining + wait_time; end
            default: mode = WALK;
        endcase
        if (!started || control == HALT || clearance != 0 || control == EDIT) begin
            lamps_a = RED;
            lamps_b = RED;
            if (!started || control == HALT) mode = STOP;
            else if (clearance != 0) mode = CLEAR;
            else begin
                mode = saved ? SAVED : SETUP;
                time_a = draft_a;
                time_b = draft_b;
            end
        end else if (control == FORCE_A || control == FORCE_B) begin
            mode = MANUAL;
            lamps_a = control == FORCE_A ? GREEN : RED;
            lamps_b = control == FORCE_B ? GREEN : RED;
        end
    end
endmodule
