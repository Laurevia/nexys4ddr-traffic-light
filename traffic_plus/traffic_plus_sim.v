`timescale 1ns/1ps

module traffic_plus_sim;
    `include "modes.vh"
    reg clk = 0, reset_n = 0;
    reg manual = 0, select_b = 0, setup = 0, emergency = 0, adaptive = 0;
    reg left = 0, right = 0, up = 0, down = 0, center = 0;
    wire [2:0] mode, lamps_a, lamps_b;
    wire [5:0] time_a, time_b, next_a, next_b, special_time;
    wire [6:0] cars_a, cars_b;
    wire [9:0] walk_frames;
    wire pending, edit_b;
    reg passed = 0;
    integer elapsed;
    always #5 clk = ~clk;
    traffic_controller dut (
        .clk(clk), .reset_n(reset_n), .frame_end(1'b1), .manual(manual), .select_b(select_b),
        .setup(setup), .emergency(emergency), .adaptive(adaptive), .left(left), .right(right),
        .up(up), .down(down), .center(center), .mode(mode), .lamps_a(lamps_a), .lamps_b(lamps_b),
        .time_a(time_a), .time_b(time_b), .cars_a(cars_a), .cars_b(cars_b), .next_a(next_a),
        .next_b(next_b), .pending(pending), .edit_b(edit_b), .special_time(special_time),
        .walk_frames(walk_frames)
    );
    reg [9:0] pins = 0;
    reg consume = 0;
    wire [4:0] switches, taps;
    panel_inputs #(.SAMPLE_DIV(1)) inputs (
        .clk(clk), .reset_n(reset_n), .frame_end(consume), .pins(pins),
        .switches(switches), .taps(taps)
    );
    task advance;
        input integer count;
        begin repeat (count) @(negedge clk); end
    endtask
    task verify;
        input condition;
        input [8*48-1:0] label;
        begin
            if (condition !== 1'b1) begin
                $display("FAIL: %s at %0t mode=%d lamps=%b/%b times=%d/%d", label, $time, mode, lamps_a, lamps_b, time_a, time_b);
                $finish;
            end
        end
    endtask
    task restart;
        begin
            reset_n = 0;
            {manual, select_b, setup, emergency, adaptive} = 0;
            {left, right, up, down, center} = 0;
            advance(2);
            reset_n = 1;
            advance(1);
        end
    endtask
    always @(negedge clk) begin
        if (reset_n) begin
            verify(lamps_a == RED || lamps_b == RED, "conflicting directions");
            if (mode == WALK || mode == STOP || mode == CLEAR || mode == SETUP || mode == SAVED)
                verify(lamps_a == RED && lamps_b == RED, "all-red interlock");
        end
    end
    initial begin
        restart;
        for (elapsed = 0; elapsed < 60; elapsed = elapsed + 1) begin
            if (elapsed < 20) verify(lamps_a == GREEN && time_a == 20-elapsed && time_b == 25-elapsed, "EW green");
            else if (elapsed < 25) verify(lamps_a == YELLOW && time_a == 25-elapsed && time_b == time_a, "EW yellow");
            else if (elapsed < 55) verify(lamps_b == GREEN && time_b == 55-elapsed && time_a == 60-elapsed, "NS green");
            else verify(lamps_b == YELLOW && time_b == 60-elapsed && time_a == time_b, "NS yellow");
            advance(60);
        end
        verify(mode == AUTO && time_a == 20 && time_b == 25, "default wrap");
        center = 1; advance(1); center = 0;
        verify(pending && time_b == 35 && lamps_a == GREEN, "pedestrian queued");
        advance(1498);
        verify(lamps_a == YELLOW && time_a == 1 && time_b == 11, "full yellow before walk");
        center = 1; advance(1); center = 0;
        verify(mode == WALK && !pending && special_time == 10 && walk_frames == 0, "crossing");
        advance(120); center = 1; advance(1); center = 0;
        emergency = 1; manual = 1; setup = 1; advance(180);
        verify(mode == STOP && walk_frames == 121, "emergency freezes crossing");
        emergency = 0; advance(120);
        verify(mode == CLEAR && special_time == 1, "release clearance");
        advance(1);
        verify(mode == WALK && walk_frames == 121, "resume crossing before manual");
        manual = 0; setup = 0; advance(479);
        verify(lamps_b == GREEN && time_b == 30 && !pending, "one walk per request");
        advance(2099); center = 1; advance(1); center = 0;
        verify(mode == WALK, "last frame request");
        advance(599);
        verify(mode == WALK && walk_frames == 599 && special_time == 1, "final walk frame");
        advance(1);
        verify(mode == AUTO && time_a == 20 && walk_frames == 0, "NS crossing back to EW");
        $display("PLUS_AUTO_WALK_STOP_PASS");

        advance(90); manual = 1; select_b = 1; advance(121);
        verify(mode == MANUAL && lamps_b == GREEN && time_a == 19, "manual NS");
        select_b = 0; advance(1); verify(mode == CLEAR, "manual interlock");
        advance(120); verify(mode == MANUAL && lamps_a == GREEN, "manual EW");
        manual = 0; advance(150);
        verify(mode == AUTO && time_a == 19, "frozen fractional second");
        advance(1); verify(time_a == 18, "manual exact resume");
        restart;
        setup = 1; advance(1); down = 1; advance(50); down = 0;
        verify(mode == SETUP && time_a == 5 && next_a == 20, "clamp draft lower");
        setup = 0; advance(121); verify(next_a == 20, "cancel draft");
        setup = 1; advance(1); up = 1; advance(2); up = 0;
        right = 1; advance(1); right = 0; up = 1; advance(40); up = 0;
        center = 1; advance(1); center = 0;
        verify(mode == SAVED && edit_b && next_a == 22 && next_b == 45, "save both, clamp upper");
        setup = 0; advance(121); advance(1500);
        verify(time_b == 30, "no mid-cycle retime");
        advance(2100); verify(time_a == 22, "apply EW");
        advance(1620); verify(time_b == 45 && time_a == 50, "apply NS");
        $display("PLUS_MANUAL_SETUP_PASS");

        restart;
        adaptive = 1; left = 1; advance(2);
        verify(next_a == 25 && next_b == 25, "balanced flow");
        advance(1); left = 0;
        verify(next_a == 35 && next_b == 15 && time_a == 20, "EW demand");
        advance(3597);
        verify(time_a == 35 && cars_a == 0, "adaptive boundary");
        right = 1; advance(110); right = 0;
        verify(cars_b == 99 && next_a == 15 && next_b == 35, "saturated NS demand");
        advance(2290); verify(time_b == 15, "committed NS time");
        advance(1200); verify(time_a == 15 && cars_b == 0, "NS priority");
        adaptive = 0; advance(3600); verify(time_a == 20 && next_b == 30, "restore default");
        pins = 1; advance(2); pins = 0; advance(10); verify(taps == 0, "reject bounce");
        pins = 1; advance(8); verify(taps == 1, "latch press");
        consume = 1; advance(1); consume = 0; advance(12);
        verify(taps == 0, "hold is not repeated");
        $display("PLUS_FLOW_INPUT_PASS");
        restart;
        center = 1; advance(1); center = 0;
        advance(1500);
        manual = 1;
        advance(598);
        verify(mode == WALK && walk_frames == 599, "defer manual until walk ends");
        advance(1);
        verify(mode == CLEAR && walk_frames == 0, "walk to manual interlock");
        advance(120);
        verify(mode == MANUAL && lamps_a == GREEN, "queued manual direction");
        $display("PLUS_WALK_HANDOFF_PASS");
        passed = 1;
        $display("TRAFFIC_PLUS_SIM_PASS");
    end
endmodule
