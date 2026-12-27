`timescale 1ns/1ps
// A lookup is confined to one physical lane. The moving sample is taken
// behind the raster pixel, so crossing a cell boundary never clones a car.
module road_sample(
    input wire [351:0] cars,input wire [175:0] moving,
    input wire [7:0] base,input wire [9:0] along,
    input wire [3:0] offset,input wire [3:0] across,
    input wire night,halt,enable,
    output reg [11:0] rgb);
    wire [9:0] back=along-offset;
    wire [7:0] here=base+along[9:4];
    wire [7:0] from=base+back[9:4];
    wire rolling=along>=offset && moving[from];
    wire [7:0] origin=rolling ? from : here;
    wire [1:0] model=cars[{origin,1'b0}+:2];
    wire [3:0] u=rolling ? back[3:0] : along[3:0];
    wire [3:0] v=across;
    wire coach=model==3;
    wire cab=model==1;
    wire [11:0] body=coach ? 12'hdef : cab ? 12'hfa3 : 12'h3cf;
    wire [11:0] shade=coach ? 12'h789 : cab ? 12'hc42 : 12'h168;
    always @* begin
        rgb=0;
        if(enable && (rolling || !moving[here]) && model!=0) begin
            if(night && u==15 && v>=4 && v<=11) rgb=12'hba7;
            if(u>=2 && u<=14 && v>=4 && v<=13) rgb=12'h122;
            if(u>=1 && u<=14 && v>=3 && v<=12) begin
                rgb=(v==12 || u==1) ? shade : body;
                if(v==3 && u>2 && u<13) rgb=12'hfff;
                if((u==1 || u==14) && (v==3 || v==12)) rgb=12'h223;
                if((v==3 || v==12) && (u==3 || u==4 || u==10 || u==11)) rgb=12'h112;
                if(u>=4 && u<=11 && v>=4 && v<=11) rgb=12'h123;
                if(u==10 && v>=5 && v<=10) rgb=12'h69a;
                if(u>=5 && u<=9 && v>=5 && v<=10) rgb=body;
                if(cab && u==7 && v>=6 && v<=9) rgb=12'hfff;
                if(coach && u>=3 && u<=10 && v>=5 && v<=10) rgb=v==10 ? 12'h69b : 12'hfff;
                if(coach && u>=5 && u<=7 && v>=7 && v<=8) rgb=12'h789;
                if((v==4 || v==5 || v==10 || v==11) && u==14) rgb=night ? 12'hfff : 12'hffa;
                if((v==4 || v==5 || v==10 || v==11) && u<=2) rgb=(!rolling || halt) ? 12'hf21 : 12'h913;
            end
        end
    end
endmodule

module traffic_art(
    input wire clk,reset_n,frame_end,city,night,
    input wire [9:0] x,y,u,walk_frames,
    input wire [1:0] jid,input wire [11:0] anim,
    input wire [351:0] cars,input wire [175:0] moving,
    input wire [3:0] alert,offset,
    input wire [4:0] timer,fraction,
    input wire [2:0] mode,la,lb,
    input wire pending,waiting,
    output reg [11:0] sprite);
    wire [11:0] highway,side;
    wire east=y>=240;
    wire north=u>=128;
    wire halted=alert==5 || alert==7;
    road_sample main_lane(.cars(cars),.moving(moving),.base(east ? 8'd0 : 8'd40),
        .along(east ? x : 10'd639-x),.across(east ? y[3:0]-4'd12 : 4'd3-y[3:0]),
        .enable((y>=212 && y<228)||(y>=252 && y<268)),
        .offset(offset),.night(night),.halt(halted),.rgb(highway));
    // The approach stretches over a wider intersection than the cell grid.
    wire [9:0] depth=y<208 ? y-96 : y>=272 ? y-128 : 112+((y-208)>>1);
    road_sample cross_lane(.cars(cars),.moving(moving),.base(8'd80+{jid,5'b0}+(north ? 8'd16 : 8'd0)),
        .along(north ? 10'd255-depth : depth),.across(north ? ~u[3:0] : u[3:0]),
        .enable(u>=112 && u<144 && y>=96 && y<384),
        .offset(offset),.night(night),.halt(halted),.rgb(side));
    function [11:0] person;
        input [9:0] px,py;
        input gait;
        input [11:0] shirt;
        reg [9:0] foot;
        begin
            person=0;foot=gait ? 9-px : px;
            if(px<10 && py<16) begin
                if(py>=13 && px>0) person=12'h234;
                if(py>=9 && ((foot>=2 && foot<=3 && py<15)||(foot>=6 && foot<=7 && py<13))) person=12'h124;
                if(py>=5 && py<=10 && px>=2 && px<=7) person=shirt;
                if(py>=6 && py<=9 && (foot==1 || foot==8)) person=12'hfc9;
                if(py>=1 && py<=5 && px>=3 && px<=6) person=12'hfc9;
                if(py<=2 && px>=2 && px<=7) person=12'h421;
                if(py==3 && px==6) person=12'h532;
            end
        end
    endfunction
    wire [9:0] walk_pos=alert==3 ? ((8-timer)*30+fraction)*3/8 : 0;
    wire [11:0] foot1=person(u-108,y-185-walk_pos,anim[3],12'hf65);
    wire [11:0] foot2=person(u-138,y-277+walk_pos,anim[3],12'h6ed);
    wire [11:0] foot3=person(u-109,y-167-walk_pos,~anim[3],12'hfc5);
    // A separate rescue lane keeps the ambulance visible over stopped queues.
    wire [9:0] rescue_time=(12-timer)*30+fraction;
    wire [9:0] ax=x+40-((rescue_time*61)>>5);
    wire [9:0] ay=y-232;
    reg [11:0] ambulance;
    always @* begin
        ambulance=0;
        if(ax<40 && ay<16) begin
            if(ay>=2 && ay<=13 && ax>=2 && ax<=35) ambulance=12'hfff;
            if(ay==2 || ay==13) ambulance=12'h235;
            if(ax<24 && ax>2 && (ay==4 || ay==11)) ambulance=12'hf43;
            if(ax>=24 && ax<31 && ay>2 && ay<13) ambulance=12'h257;
            if(ax==29 && ay>=4 && ay<=10) ambulance=12'h8df;
            if((ax>=12 && ax<15 && ay>=4 && ay<12)||(ax>=9 && ax<18 && ay>=6 && ay<10)) ambulance=12'hf22;
            if(ax>=20 && ax<24 && ay>1 && ay<14) ambulance=(anim[3]^ay[3]) ? 12'hf11 : 12'h17f;
            if(ax>=19 && ax<=24 && (ay<=1 || ay>=14)) ambulance=(anim[3]^ay[3]) ? 12'hf98 : 12'h7ef;
            if(ax>=35 && ax<38 && ((ay>=3 && ay<=5)||(ay>=10 && ay<=12))) ambulance=12'hff9;
            if((ax==6 || ax==7 || ax==30 || ax==31) && (ay<3 || ay>=13)) ambulance=12'h112;
        end
    end

    // Single-intersection illustration. Stop at the near line, clear the
    // intersection once committed, and feed the next vehicle from offscreen.
    reg [9:0] hpos,vpos;
    reg right_turn;
    function [9:0] run;
        input [9:0] pos,limit,last;
        input go,hold;
        begin
            if(hold) run=pos;
            else if(pos==limit && !go) run=limit;
            else run=pos>=last ? 0 : pos+2;
        end
    endfunction
    always @(posedge clk) begin
        if(!reset_n) begin hpos<=148; vpos<=90; right_turn<=0; end
        else if(frame_end && !city) begin
            if(hpos>=640 && mode!=4) right_turn<=~right_turn;
            hpos<=run(hpos,148,640,la[0],mode==4);
            vpos<=run(vpos,90,480,lb[0],mode==4);
        end
    end
    function [11:0] car;
        input [9:0] dist_a,dist_b;
        input [11:0] paint;
        input idle;
        begin
            car=0;
            if(dist_a<44 && dist_b<24) begin
                car=paint;
                if((dist_a<3 || dist_a>40) && (dist_b<3 || dist_b>20)) car=0;
                if(dist_a>=7 && dist_a<35 && dist_b>=2 && dist_b<=21) car=12'h123;
                if(dist_a>=11 && dist_a<26 && dist_b>=4 && dist_b<=19) car=paint;
                if(dist_a>=28 && dist_a<33 && dist_b>=4 && dist_b<=19) car=12'h58a;
                if(dist_a>=28 && dist_a<33 && dist_b==6) car=12'h9df;
                if(dist_a<2 && (dist_b>=4 && dist_b<9 || dist_b>=15 && dist_b<20)) car=idle ? 12'hf21 : 12'h911;
                if(dist_a>=41 && (dist_b>=4 && dist_b<9 || dist_b>=15 && dist_b<20)) car=12'hffb;
                if((dist_a>=6 && dist_a<=11 || dist_a>=32 && dist_a<=37) && (dist_b<2 || dist_b>=22)) car=12'h112;
            end
        end
    endfunction
    // Quarter circle of radius 40 px, sampled at equal arc intervals.
    // Inverse-rotate raster coordinates into the car's local frame.
    reg signed [11:0] cx,cy;
    reg signed [6:0] sn,cs;
    wire signed [11:0] px=$signed({2'b00,x})-cx;
    wire signed [11:0] py=$signed({2'b00,y})-cy;
    wire signed [19:0] lon=px*cs+py*sn;
    wire signed [19:0] lat=py*cs-px*sn;
    wire [9:0] local_x=lon[14:5]+22;
    wire [9:0] local_y=lat[14:5]+12;
    always @* begin
        cx=0;cy=0;sn=0;cs=32;
        if(hpos>=276) begin cx=274;cy=hpos+30;sn=32;cs=0;end
        else if(hpos>=212) begin
            case(hpos[9:1]-106)
                 0: begin cx=234;cy=266;sn=0;cs=32;end
                 1: begin cx=236;cy=266;sn=2;cs=32;end
                 2: begin cx=238;cy=266;sn=3;cs=32;end
                 3: begin cx=240;cy=266;sn=5;cs=32;end
                 4: begin cx=242;cy=267;sn=6;cs=31;end
                 5: begin cx=244;cy=267;sn=8;cs=31;end
                 6: begin cx=246;cy=268;sn=9;cs=31;end
                 7: begin cx=247;cy=268;sn=11;cs=30;end
                 8: begin cx=249;cy=269;sn=12;cs=30;end
                 9: begin cx=251;cy=270;sn=14;cs=29;end
                10: begin cx=253;cy=271;sn=15;cs=28;end
                11: begin cx=255;cy=272;sn=16;cs=27;end
                12: begin cx=256;cy=273;sn=18;cs=27;end
                13: begin cx=258;cy=274;sn=19;cs=26;end
                14: begin cx=259;cy=275;sn=20;cs=25;end
                15: begin cx=261;cy=276;sn=21;cs=24;end
                16: begin cx=262;cy=278;sn=23;cs=23;end
                17: begin cx=264;cy=279;sn=24;cs=21;end
                18: begin cx=265;cy=281;sn=25;cs=20;end
                19: begin cx=266;cy=282;sn=26;cs=19;end
                20: begin cx=267;cy=284;sn=27;cs=18;end
                21: begin cx=268;cy=285;sn=27;cs=16;end
                22: begin cx=269;cy=287;sn=28;cs=15;end
                23: begin cx=270;cy=289;sn=29;cs=14;end
                24: begin cx=271;cy=291;sn=30;cs=12;end
                25: begin cx=272;cy=293;sn=30;cs=11;end
                26: begin cx=272;cy=294;sn=31;cs=9;end
                27: begin cx=273;cy=296;sn=31;cs=8;end
                28: begin cx=273;cy=298;sn=31;cs=6;end
                29: begin cx=274;cy=300;sn=32;cs=5;end
                30: begin cx=274;cy=302;sn=32;cs=3;end
                31: begin cx=274;cy=304;sn=32;cs=2;end
                default: begin cx=274;cy=306;sn=32;cs=0;end
            endcase
        end
    end
    wire turning=right_turn && hpos>=212;
    wire [11:0] he=car(turning ? local_x : x-hpos,turning ? local_y : y-254,
        right_turn ? 12'h8d9 : 12'hfb4,!la[0]);
    wire [11:0] hw=car(639-x-hpos,y-202,12'h4df,!la[0]);
    wire [11:0] vs=car(y-vpos,x-263,12'hf75,!lb[0]);
    wire [11:0] vn=car(479-y-vpos,x-353,12'hcef,!lb[0]);
    wire [9:0] pstep=mode==6 ? ((walk_frames*9)>>5) : 0;
    wire [11:0] ped1=person((x-206)>>1,(y-143-pstep)>>1,anim[3],12'hfa3);
    wire [11:0] ped2=person((x-411)>>1,(y-304+pstep)>>1,anim[3],12'h4de);
    always @* begin
        sprite=0;
        if(city) begin
            if(side!=0) sprite=side;
            if(highway!=0) sprite=highway;
            if(alert==3 || waiting) begin
                if(foot1!=0) sprite=foot1;
                if(foot2!=0) sprite=foot2;
                if(foot3!=0) sprite=foot3;
            end
            if(alert==4 && ambulance!=0) sprite=ambulance;
        end else begin
            if(he!=0) sprite=he;
            if(hw!=0) sprite=hw;
            if(vs!=0) sprite=vs;
            if(vn!=0) sprite=vn;
            if(mode==6 || pending) begin
                if(ped1!=0) sprite=ped1;
                if(ped2!=0) sprite=ped2;
            end
        end
    end
endmodule
