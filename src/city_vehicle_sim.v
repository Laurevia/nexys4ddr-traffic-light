`timescale 1ns/1ps
// Index grows in the direction of travel. A 16-pixel cell holds one car or is empty.
// Compute all movements from the same snapshot. No entry unless the exit is free.
module city_lane #(parameter N=40)(
    input wire clk, reset_n, plan, commit, spawn,
    input wire [1:0] paint,
    input wire [2:0] go,
    output reg [N*2-1:0] cars,
    output reg [N-1:0] moving,
    output wire admitted, departed,
    output wire [5:0] queued
);
    wire [N-1:0] occupied, advance;
    wire [N+2:0] ahead = {3'b000, occupied};
    genvar k;
    generate for(k=0;k<N;k=k+1) begin:cell_slot
        assign occupied[k] = |cars[k*2+:2];
        if (k==6 || k==18 || k==30)
            assign advance[k] = occupied[k] && go[(k-6)/12] && !(|ahead[k+1+:3]);
        else
            assign advance[k] = occupied[k] && !ahead[k+1];
    end endgenerate
    assign admitted = spawn && !occupied[0];
    assign departed = moving[N-1];
    function [5:0] population;
        input [N-1:0] bits;
        integer j;
        begin
            population=0;
            for(j=0;j<N;j=j+1) population=population+bits[j];
        end
    endfunction
    assign queued=population(occupied & ~moving);
    integer i;
    always @(posedge clk) begin
        if (!reset_n) begin
            cars <= 0;
            moving <= 0;
        end else if (plan) moving <= advance;
        else if (commit) begin
            if(admitted) cars[1:0] <= paint;
            else if(moving[0]) cars[1:0] <= 0;
            for(i=1;i<N;i=i+1) begin
                if (moving[i-1]) cars[2*i+:2] <= cars[2*i-2+:2];
                else if (moving[i]) cars[2*i+:2] <= 0;
            end
        end
    end
endmodule

// Two through lanes and six side-road approaches, in screen order.
module city_vehicle_sim(
    input wire clk, reset_n, plan, commit, add_ew, add_ns,
    input wire [2:0] green_ew, green_ns,
    output wire [351:0] cars,
    output wire [175:0] moving,
    output wire [6:0] q_ew,q_ns,
    output wire [3:0] exits,
    output wire [1:0] new_ew,
    output wire [2:0] new_ns
);
    reg [31:0] random_bits;
    reg [4:0] boost_ew,boost_ns;
    reg [7:0] rush;
    wire [7:0] admitted,departed;
    wire [5:0] stopped [0:7];
    wire [7:0] spawn;
    wire [3:0] rate_ew = boost_ew!=0 ? 14 : rush[7] ? 2 : 4;
    wire [3:0] rate_ns = boost_ns!=0 ? 12 : rush[7] ? 4 : 2;
    always @(posedge clk) begin
        if(!reset_n) begin
            random_bits <= 32'hd2b71453;
            boost_ew<=0; boost_ns<=0; rush<=0;
        end else begin
            if(commit) begin
                random_bits<={random_bits[24:0], random_bits[31:25]^random_bits[21:15]^random_bits[14:8]^random_bits[7:1]};
                rush<=rush+1'b1;
                if(boost_ew!=0) boost_ew<=boost_ew-1'b1;
                if(boost_ns!=0) boost_ns<=boost_ns-1'b1;
            end
            if(add_ew) boost_ew<=24;
            if(add_ns) boost_ns<=24;
        end
    end
    genvar lane;
    generate for(lane=0;lane<8;lane=lane+1) begin:roads
        localparam N=lane<2 ? 40 : 16;
        localparam BASE=lane<2 ? lane*40 : 80+16*(lane-2);
        wire [2:0] go;
        if(lane==0) assign go=green_ew;
        else if(lane==1) assign go={green_ew[0],green_ew[1],green_ew[2]};
        else assign go={2'b0,green_ns[(lane-2)/2]};
        wire [1:0] shade=random_bits[(lane*4+12)%32+:2];
        assign spawn[lane] = random_bits[4*lane+:4] < (lane<2 ? rate_ew : rate_ns);
        city_lane #(.N(N)) road(
            .clk(clk),.reset_n(reset_n),.plan(plan),.commit(commit),.go(go),
            .spawn(spawn[lane]),.paint(shade==0 ? 2'd3 : shade),
            .cars(cars[BASE*2+:N*2]),.moving(moving[BASE+:N]),
            .admitted(admitted[lane]),.departed(departed[lane]),.queued(stopped[lane]));
    end endgenerate
    assign q_ew=stopped[0]+stopped[1];
    assign q_ns=stopped[2]+stopped[3]+stopped[4]+stopped[5]+stopped[6]+stopped[7];
    assign new_ew=admitted[0]+admitted[1];
    assign new_ns=admitted[2]+admitted[3]+admitted[4]+admitted[5]+admitted[6]+admitted[7];
    assign exits=departed[0]+departed[1]+departed[2]+departed[3]+
                 departed[4]+departed[5]+departed[6]+departed[7];
endmodule
