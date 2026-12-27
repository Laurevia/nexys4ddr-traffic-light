`timescale 1ns/1ps
module traffic_city_core(
    input wire clk, reset_n, frame_end, active, fast, stop, mute,
    input wire [4:0] taps,
    input wire demo,
    input wire [5:0] show_sec,
    input wire show_pulse,
    output wire [8:0] visible_ew,visible_ns,
    output wire [351:0] cars,
    output wire [175:0] moving,
    output wire [3:0] offset,status,
    output wire [4:0] timer,slot,
    output wire [15:0] passed,
    output wire [383:0] history,
    output wire [7:0] peak_queue,
    output wire walk_pending,priority_pending,
    output wire online, display_stats,
    output reg [7:0] volume,shock,
    output wire [4:0] fraction,
    input wire M_DATA,ACL_MISO,
    output wire M_CLK,M_LRSEL,ACL_MOSI,ACL_SCLK,ACL_CSN,

    output wire [2:0] lamps_a,lamps_b,
    output wire [6:0] cars_a,cars_b,
    output wire [5:0] next_a,next_b,
    output wire led7,led8
);
    `include "modes.vh"
    wire clap,siren,quake;
    wire [7:0] mic_level,vibration;
    city_audio audio(.clk(clk),.reset_n(reset_n),.mic_data(M_DATA),.mic_clk(M_CLK),
        .mic_lrsel(M_LRSEL),.clap_event(clap),.siren_event(siren),.level(mic_level));
    city_accel accel(.clk(clk),.reset_n(reset_n),.acl_miso(ACL_MISO),.acl_mosi(ACL_MOSI),
        .acl_sclk(ACL_SCLK),.acl_csn(ACL_CSN),.quake_event(quake),.online(online),.vibration(vibration));
    reg [2:0] events;
    reg page;
    assign display_stats=page ^ (demo && show_sec>=46 && show_sec<55);
    wire demo_event=demo && show_pulse;
    wire [2:0] requests=mute ? 3'b0 : (events | {quake,siren,clap});
    always @(posedge clk) begin
        if(!reset_n || !active) begin
            events<=0; page<=0; volume<=0; shock<=0;
        end else begin
            events<=frame_end ? 0 : requests;
            if(frame_end) begin
                if(taps[1]) page<=!page;
                volume<=mic_level;
                shock<=vibration;
            end
        end
    end
    wire [8:0] ew,ns;
    wire [3:0] alert;
    city_controller controller(.clk(clk),.reset_n(reset_n),.frame_end(frame_end && active),
        .fast(fast),.stop(stop),.clap_event(requests[0] || (demo_event && show_sec==10)),
        .siren_event(requests[1] || (demo_event && show_sec==25)),
        .quake_event(requests[2]),.center(taps[0]),.add_ew(taps[4] || (demo_event && show_sec==1)),
        .add_ns(taps[3] || (demo_event && show_sec==37)),
        .ew(ew),.ns(ns),.cars(cars),.moving(moving),.offset(offset),.fraction(fraction),
        .q_ew(cars_a),.q_ns(cars_b),.passed(passed),.history(history),.peak_queue(peak_queue),
        .predict_ew(next_a),.predict_ns(next_b),.alert(alert),.timer(timer),.slot(slot),
        .walk_pending(walk_pending),.priority_pending(priority_pending));
    assign status=stop && alert!=7 ? 4'd5 : alert;
    assign visible_ew=stop ? {3{RED}} : ew;
    assign visible_ns=stop ? {3{RED}} : ns;
    assign lamps_a=visible_ew[2:0];
    assign lamps_b=visible_ns[2:0];
    assign led7=status==3 || status==4 || status==7;
    assign led8=walk_pending || priority_pending || status==7;
endmodule
