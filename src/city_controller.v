`timescale 1ns/1ps
// Forecast the next 32 s with the recent 8 s of admissions. Through traffic
// visits three junctions. Score parallel splits by squared residual demand.
// Capacity model: one car per two seconds in each direction at each of three junctions.
module city_predict(
    input wire clk,reset_n,commit,second,
    input wire [1:0] new_ew,
    input wire [2:0] new_ns,
    input wire [6:0] q_ew,q_ns,
    output reg [5:0] best
);
    reg [23:0] recent_e;
    reg [31:0] recent_n;
    reg [5:0] arrivals_e;
    reg [6:0] arrivals_n;
    reg [2:0] partial_e;
    reg [3:0] partial_n;
    reg [8:0] de,dn;
    wire [18:0] cost [0:4];
    genvar k;
    generate for(k=0;k<5;k=k+1) begin:alternative
        localparam integer E=7+3*k;
        localparam integer N=26-E;
        wire [8:0] re=de>E*3 ? de-E*3 : 0;
        wire [8:0] rn=dn>N*3 ? dn-N*3 : 0;
        reg [17:0] square_e,square_n;
        always @(posedge clk) begin
            square_e<=re*re;
            square_n<=rn*rn;
        end
        // Small penalty for extreme splits when service capacities suffice.
        assign cost[k]=square_e+square_n+(E-13)*(E-13);
    end endgenerate
    wire [2:0] a=cost[0]<cost[1] ? 0 : 1;
    wire [2:0] b=cost[4]<cost[3] ? 4 : 3;
    wire [2:0] c=cost[a]<cost[b] ? a : b;
    wire [2:0] winner=cost[c]<cost[2] ? c : 2;
    always @(posedge clk) begin
        if(!reset_n) begin
            recent_e<=0; recent_n<=0; arrivals_e<=0; arrivals_n<=0;
            partial_e<=0; partial_n<=0; best<=13; de<=0; dn<=0;
        end else begin
            // Extrapolate demand over 32 s from a rolling 8 s observation.
            de<=q_ew+arrivals_e*12;
            dn<=q_ns+arrivals_n*4;
            best<=7+winner*3;
            if(commit && !second) begin
                partial_e<=new_ew; partial_n<=new_ns;
            end else if(second) begin
                recent_e<={recent_e[20:0],partial_e+new_ew};
                recent_n<={recent_n[27:0],partial_n+new_ns};
                arrivals_e<=arrivals_e+partial_e+new_ew-recent_e[23:21];
                arrivals_n<=arrivals_n+partial_n+new_ns-recent_n[31:28];
            end
        end
    end
endmodule

module city_controller(
    input wire clk,reset_n,frame_end,fast,stop,clap_event,siren_event,quake_event,
    input wire center,add_ew,add_ns,
    output wire [8:0] ew,ns,
    output wire [351:0] cars,
    output wire [175:0] moving,
    output wire [3:0] offset,
    output wire [6:0] q_ew,q_ns,
    output reg [15:0] passed,
    output reg [383:0] history,
    output reg [7:0] peak_queue,
    output reg [5:0] predict_ew,
    output wire [5:0] predict_ns,
    output wire [3:0] alert,
    output reg [4:0] timer,
    output reg walk_pending,priority_pending,
    output reg [4:0] slot,
    output wire [4:0] fraction
);
    localparam NORMAL=0, AMBER=1, CLEAR=2, WALK=3, MEDIC=4, HALT=5, RECOVER=6, QUAKE=7;
    localparam [2:0] RED=4,YELLOW=2,GREEN=1;
    reg [3:0] state;
    reg [4:0] subframe;
    reg half,rapid;
    reg [2:0] old_e,old_n;
    reg [5:0] split [0:2];
    wire stopped = state==HALT || state==QUAKE;
    wire freeze = stop || quake_event || stopped;
    wire plan=frame_end && !freeze && subframe==0;
    wire commit=frame_end && !freeze && subframe==(rapid ? 14 : 29);
    wire second=commit && half;
    // 0..29 is the phase of one simulated second, at either speed.
    wire [4:0] position=rapid ? {subframe[3:0],1'b0} : subframe;
    assign fraction=half ? 15+position[4:1] : position[4:1];
    // Gentle ease-in/out between consecutive lane samples.
    reg [3:0] eased;
    always @* begin
        case(position)
            0,1,2: eased=0;
            3,4: eased=1;
            5,6: eased=2;
            7,8: eased=3;
            9: eased=4;
            10,11: eased=5;
            12: eased=6;
            13,14: eased=7;
            15: eased=8;
            16,17: eased=9;
            18: eased=10;
            19,20: eased=11;
            21: eased=12;
            22,23: eased=13;
            24,25: eased=14;
            default: eased=15;
        endcase
    end
    assign offset=eased;
    assign alert=state;
    wire [2:0] green_ew,green_ns;
    wire [3:0] exits;
    wire [1:0] new_ew;
    wire [2:0] new_ns;
    wire [5:0] best;
    wire [7:0] total=q_ew+q_ns;
    assign predict_ns=26-predict_ew;
    wire ask_walk=walk_pending || clap_event || center;
    wire ask_priority=priority_pending || siren_event;
    wire [4:0] local_slot [0:2];
    genvar j;
    generate for(j=0;j<3;j=j+1) begin:signals
        assign local_slot[j]=slot-6*j;
        wire [4:0] s=local_slot[j];
        wire [2:0] e=s<split[j] ? GREEN : s<split[j]+2 ? YELLOW : RED;
        wire [2:0] n=s<split[j]+3 ? RED : s<29 ? GREEN : s<31 ? YELLOW : RED;
        assign ew[3*j+:3]=state==NORMAL ? e : state==MEDIC ? GREEN :
                          state==AMBER && old_e[j] ? YELLOW : RED;
        assign ns[3*j+:3]=state==NORMAL ? n : state==AMBER && old_n[j] ? YELLOW : RED;
        assign green_ew[j]=ew[3*j+:3]==GREEN;
        assign green_ns[j]=ns[3*j+:3]==GREEN;
    end endgenerate
    city_vehicle_sim traffic(.clk(clk),.reset_n(reset_n),.plan(plan),.commit(commit),
        .add_ew(frame_end && add_ew),.add_ns(frame_end && add_ns),
        .green_ew(green_ew),.green_ns(green_ns),.cars(cars),.moving(moving),
        .q_ew(q_ew),.q_ns(q_ns),.new_ew(new_ew),.new_ns(new_ns),.exits(exits));
    city_predict predictor(.clk(clk),.reset_n(reset_n),.commit(commit),.second(second),
        .new_ew(new_ew),.new_ns(new_ns),.q_ew(q_ew),.q_ns(q_ns),.best(best));
    integer i;
    always @(posedge clk) begin
        if(!reset_n) begin
            subframe<=0; half<=0; rapid<=0; slot<=0;
            state<=NORMAL; timer<=0; walk_pending<=0; priority_pending<=0;
            old_e<=0; old_n<=0; passed<=0; history<=0; peak_queue<=0;
            predict_ew<=13;
            for(i=0;i<3;i=i+1) split[i]<=13;
        end else if(frame_end) begin
            predict_ew<=best;
            if(quake_event || state==QUAKE) begin
                state<=QUAKE;
                walk_pending<=0; priority_pending<=0;
                if(!quake_event && center && !stop) begin state<=RECOVER; timer<=3; end
            end else if(stop) begin
                state<=HALT;
                walk_pending<=0; priority_pending<=0;
            end else if(state==HALT) begin
                state<=RECOVER; timer<=3;
            end else begin
                if((clap_event || center) && state!=WALK) walk_pending<=1;
                if(siren_event && state!=MEDIC) priority_pending<=1;
                if(commit) begin
                    rapid<=fast;
                    subframe<=0;
                    half<=!half;
                    passed<=passed>65535-exits ? 16'hffff : passed+exits;
                end else subframe<=subframe+1'b1;
                if(second) begin
                    history<={history[375:0],total};
                    if(total>peak_queue) peak_queue<=total;
                    if(state==NORMAL) begin
                        if(ask_walk || ask_priority) begin
                            for(i=0;i<3;i=i+1) begin
                                old_e[i]<=ew[3*i+:3]!=RED;
                                old_n[i]<=ns[3*i+:3]!=RED;
                            end
                            state<=AMBER; timer<=2;
                        end else begin
                            slot<=slot+1'b1;
                            for(i=0;i<3;i=i+1)
                                if(local_slot[i]==31) split[i]<=predict_ew;
                        end
                    end else if(timer>1) timer<=timer-1'b1;
                    else case(state)
                        AMBER: begin state<=CLEAR; timer<=1; end
                        MEDIC: begin state<=AMBER; timer<=2; old_e<=7; old_n<=0; end
                        WALK: begin state<=CLEAR; timer<=1; end
                        default: begin
                            if(ask_priority) begin
                                state<=MEDIC; timer<=12; priority_pending<=0;
                            end else if(ask_walk) begin
                                state<=WALK; timer<=8; walk_pending<=0;
                            end else begin
                                state<=NORMAL; timer<=0; slot<=0;
                                for(i=0;i<3;i=i+1) split[i]<=predict_ew;
                            end
                        end
                    endcase
                end
            end
        end
    end
endmodule
