`timescale 1ns/1ps

module traffic_city_top (
    input wire CLK100MHZ, CPU_RESETN,
    input wire SW0, SW1, SW2, SW3, SW4, SW5, SW6, SW7,
    input wire SW8,SW9,SW10,SW11,SW12,SW13,SW14,SW15,
    input wire M_DATA,ACL_MISO,
    output wire M_CLK,M_LRSEL,ACL_MOSI,ACL_SCLK,ACL_CSN,LED6,
    input wire BTNL, BTNR, BTNU, BTND, BTNC,
    output wire [2:0] EW_LAMPS, NS_LAMPS,
    output wire LED16_R, LED16_G, LED16_B, LED17_R, LED17_G, LED17_B,
    output wire LED7, LED8,
    output wire [6:0] SEG,
    output wire [7:0] AN,
    output wire DP,
    output wire [3:0] VGA_R, VGA_G, VGA_B,
    output wire VGA_HS, VGA_VS
);
    `include "modes.vh"
    wire pixel_raw, pixel_clk, feedback_raw, feedback, locked;
    MMCME2_BASE #(
        .CLKIN1_PERIOD(10.0), .DIVCLK_DIVIDE(5),
        .CLKFBOUT_MULT_F(31.5), .CLKOUT0_DIVIDE_F(25.0)
    ) video_clock (
        .CLKIN1(CLK100MHZ), .RST(1'b0), .PWRDWN(1'b0),
        .CLKFBIN(feedback), .CLKFBOUT(feedback_raw),
        .CLKOUT0(pixel_raw), .LOCKED(locked),
        .CLKFBOUTB(), .CLKOUT0B(), .CLKOUT1(), .CLKOUT1B(), .CLKOUT2(),
        .CLKOUT2B(), .CLKOUT3(), .CLKOUT3B(), .CLKOUT4(), .CLKOUT5(), .CLKOUT6()
    );
    BUFG feedback_buffer (.I(feedback_raw), .O(feedback));
    BUFG pixel_buffer (.I(pixel_raw), .O(pixel_clk));

    (* ASYNC_REG = "TRUE" *) reg [2:0] startup = 0;
    always @(posedge pixel_clk or negedge locked) begin
        if (!locked) startup <= 0;
        else startup <= {startup[1:0], CPU_RESETN};
    end
    wire ready = startup[2];
    wire frame_end;
    wire [9:0] pixel_x, pixel_y, walk_frames;
    wire [11:0] color;
    vga_640x480 video (
        .pixel_clk(pixel_clk), .ready(ready), .color(color),
        .pixel_x(pixel_x), .pixel_y(pixel_y), .frame_end(frame_end),
        .rgb({VGA_R, VGA_G, VGA_B}), .hsync(VGA_HS), .vsync(VGA_VS)
    );

    wire [4:0] switches, taps;
    panel_inputs panel (
        .clk(pixel_clk), .reset_n(ready), .frame_end(frame_end),
        .pins({SW5, SW4, SW3, SW1, SW0, BTNL, BTNR, BTNU, BTND, BTNC}),
        .switches(switches), .taps(taps)
    );

    wire [4:0] extra;
    panel_inputs extra_panel(.clk(pixel_clk),.reset_n(ready),.frame_end(frame_end),
        .pins({2'b0,SW7,SW6,SW2,5'b0}),.switches(extra),.taps());
    wire city;
    mode_toggle select_mode(.clk(pixel_clk),.reset_n(ready),.frame_end(frame_end),
        .up(taps[2]),.setup_mode(switches[2]),.sw2(extra[0]),.city_mode(city));
    wire [4:0] low_options,high_options;
    panel_inputs style_panel(.clk(pixel_clk),.reset_n(ready),.frame_end(frame_end),
        .pins({SW12,SW11,SW10,SW9,SW8,5'b0}),.switches(low_options),.taps());
    panel_inputs display_panel(.clk(pixel_clk),.reset_n(ready),.frame_end(frame_end),
        .pins({2'b0,SW15,SW14,SW13,5'b0}),.switches(high_options),.taps());
    reg [7:0] options;
    always @(posedge pixel_clk)
        if(!ready) options<=0;
        else if(frame_end) options<={high_options[2:0],low_options};
    wire [8:0] visible_ew,visible_ns;
    wire [351:0] cars;
    wire [175:0] moving;
    wire [3:0] offset,status;
    wire [4:0] timer,slot,fraction;
    wire [15:0] passed;
    wire [383:0] history;
    wire [7:0] peak_queue,volume,shock;
    wire walk_pending,priority_pending,online,display_stats;
    wire demo=options[7] && city;
    wire [5:0] show_sec;
    wire show_pulse;
    wire [1:0] sky,weather;
    wire [11:0] anim;
    wire wave,heat,full;
    atmosphere effects(.clk(pixel_clk),.reset_n(ready),.frame_end(frame_end),
        .city(city),.options(options),.alert(status),.show_sec(show_sec),.show_pulse(show_pulse),
        .sky(sky),.weather(weather),.anim(anim),.wave(wave),.heat(heat),.full(full));
    wire [2:0] original_a,original_b,city_a,city_b;
    wire [6:0] city_qa,city_qb;
    wire [5:0] city_ta,city_tb;
    wire city_led7,city_led8;
    traffic_city_core network(.clk(pixel_clk),.reset_n(ready),.frame_end(frame_end),.active(city),
        .fast(extra[1]),.stop(switches[3]),.mute(extra[2]),.taps(taps),.demo(demo),.show_sec(show_sec),.show_pulse(show_pulse),
        .visible_ew(visible_ew),.visible_ns(visible_ns),.cars(cars),.moving(moving),.offset(offset),.fraction(fraction),
        .status(status),.timer(timer),.slot(slot),.passed(passed),.history(history),.peak_queue(peak_queue),
        .walk_pending(walk_pending),.priority_pending(priority_pending),.online(online),.display_stats(display_stats),
        .volume(volume),.shock(shock),
        .M_DATA(M_DATA),.M_CLK(M_CLK),.M_LRSEL(M_LRSEL),
        .ACL_MISO(ACL_MISO),.ACL_MOSI(ACL_MOSI),.ACL_SCLK(ACL_SCLK),.ACL_CSN(ACL_CSN),
        .lamps_a(city_a),.lamps_b(city_b),
        .cars_a(city_qa),.cars_b(city_qb),.next_a(city_ta),.next_b(city_tb),
        .led7(city_led7),.led8(city_led8));

    assign EW_LAMPS=switches[3] ? RED : city ? city_a : original_a;
    assign NS_LAMPS=switches[3] ? RED : city ? city_b : original_b;
    assign LED6=city;

    wire [2:0] mode;
    wire [5:0] time_a, time_b, next_a, next_b, special_time;
    wire [6:0] cars_a, cars_b;
    wire pending, edit_b;
    traffic_controller controller (
        .clk(pixel_clk), .reset_n(ready), .frame_end(frame_end && !city),
        .manual(switches[0]), .select_b(switches[1]), .setup(switches[2]),
        .emergency(switches[3]), .adaptive(switches[4]),
        .left(taps[4]), .right(taps[3]), .up(taps[2]), .down(taps[1]), .center(taps[0]),
        .mode(mode), .lamps_a(original_a), .lamps_b(original_b),
        .time_a(time_a), .time_b(time_b), .cars_a(cars_a), .cars_b(cars_b),
        .next_a(next_a), .next_b(next_b), .pending(pending), .edit_b(edit_b),
        .special_time(special_time), .walk_frames(walk_frames)
    );
    city_scene scene(
        .clk(pixel_clk),.reset_n(ready),.frame_end(frame_end),.x(pixel_x),.y(pixel_y),.city(city),
        .page(display_stats),.fast(extra[1]),.mute(extra[2]),.online(online),.waiting(walk_pending),
        .priority_wait(priority_pending),.alert(status),.offset(offset),.timer(timer),.slot(slot),.fraction(fraction),
        .ew(visible_ew),.ns(visible_ns),.cars(cars),.moving(moving),.qe(city_qa),.qn(city_qb),
        .passed(passed),.history(history),.peak(peak_queue),.volume(volume),.shock(shock),
        .a(city_ta),.b(city_tb),.mode(mode),.la(original_a),.lb(original_b),.ta(time_a),.tb(time_b),
        .na(next_a),.nb(next_b),.special(special_time),.ca(cars_a),.cb(cars_b),
        .pending(pending),.edit_b(edit_b),.walk_frames(walk_frames),.sky(sky),.weather(weather),
        .anim(anim),.wave(wave),.heat(heat),.full(full),.demo(demo),.color(color));
    // City data stays on VGA. Reset the scanner to disable all active-low anodes.
    wire digits_enabled = ready && !city;
    wire [6:0] single_seg;
    wire single_dp;
    plus_digits digits (
        .clk(pixel_clk), .reset_n(digits_enabled), .mode(mode), .edit_b(edit_b),
        .time_a(time_a), .time_b(time_b), .cars_a(cars_a), .cars_b(cars_b),
        .special_time(special_time), .an(AN), .seg(single_seg), .dp(single_dp)
    );
    assign SEG = digits_enabled ? single_seg : 7'h7f;
    assign DP = digits_enabled ? single_dp : 1'b1;

    reg [15:0] pwm;
    always @(posedge pixel_clk) begin
        if (!ready) pwm <= 0;
        else pwm <= pwm + 1'b1;
    end
    wire bright = ready && pwm[15:14] == 0;
    assign LED16_R = bright && (EW_LAMPS[2] || EW_LAMPS[1]);
    assign LED16_G = bright && (EW_LAMPS[0] || EW_LAMPS[1]);
    assign LED17_R = bright && (NS_LAMPS[2] || NS_LAMPS[1]);
    assign LED17_G = bright && (NS_LAMPS[0] || NS_LAMPS[1]);
    assign LED16_B = 0;
    assign LED17_B = 0;
    assign LED8 = city ? city_led8 : pending;
    assign LED7 = city ? city_led7 : mode == WALK && (special_time > 3 || walk_frames[4]);
endmodule
