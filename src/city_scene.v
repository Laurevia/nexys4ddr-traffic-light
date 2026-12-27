`timescale 1ns/1ps
// V4 raster compositor. All layers leave this module one pixel clock after
// their coordinates. The VGA sync/blanking signals have the same latency.
module city_scene(
    input wire clk,reset_n,frame_end,city,page,fast,mute,online,waiting,priority_wait,
    input wire [9:0] x,y,
    input wire [3:0] alert,offset,
    input wire [4:0] timer,slot,fraction,
    input wire [8:0] ew,ns,input wire [351:0] cars,input wire [175:0] moving,
    input wire [6:0] qe,qn,input wire [15:0] passed,input wire [383:0] history,
    input wire [7:0] peak,volume,shock,input wire [5:0] a,b,
    input wire [2:0] mode,la,lb,
    input wire [5:0] ta,tb,na,nb,special,input wire [6:0] ca,cb,
    input wire pending,edit_b,input wire [9:0] walk_frames,
    input wire [1:0] sky,weather,input wire [11:0] anim,
    input wire wave,heat,full,demo,
    output reg [11:0] color);
    localparam [11:0] INK=12'h123, BG=12'h012, DIM=12'h456,
        AQUA=12'h5ed, BLUE=12'h6bf, GOLD=12'hfc6, WHITE=12'heff;
    wire [11:0] paint;
    wire [1:0] alpha;
    wire fullscreen=full && !page;
    hud_text labels(.clk(clk),.reset_n(reset_n),.x(x),.y(y),.city(city),.page(page),
        .fast(fast),.mute(mute),.online(online),.waiting(waiting),.priority_wait(priority_wait),
        .full(fullscreen),.demo(demo),.sky(sky),.weather(weather),.alert(alert),.timer(timer),.slot(slot),
        .qe(qe),.qn(qn),.ca(ca),.cb(cb),.passed(passed),.peak(peak),.a(a),.b(b),
        .ta(ta),.tb(tb),.na(na),.nb(nb),.special(special),.mode(mode),.pending(pending),
        .paint(paint),.alpha(alpha));

    (* rom_style="block" *) reg [31:0] atlas[0:38399];
    (* rom_style="distributed" *) reg [47:0] palettes[0:63];
    initial begin
        $readmemh("streets.mem",atlas);
        $readmemh("colors.mem",palettes);
    end
    reg [5:0] quake_age;
    always @(posedge clk) begin
        if(!reset_n || !city || alert!=7) quake_age<=0;
        else if(frame_end && quake_age<60) quake_age<=quake_age+1'b1;
    end
    wire jitter=city && alert==7 && quake_age<60 && quake_age[2] && (y<205 || y>275);
    wire [9:0] map_x=jitter && x<636 ? x+4 : x;
    wire [15:0] addr=(city ? 16'd0 : 16'd19200)+y[9:1]*80+map_x[9:3];
    reg [31:0] word_out;
    reg [1:0] bank,sky_q;
    always @(posedge clk) begin
        word_out<=atlas[addr];
        bank<=map_x[2:1]; sky_q<=sky;
    end
    wire [5:0] idx=word_out[{bank,3'b0}+:6];
    wire [47:0] tint=palettes[idx];
    wire [11:0] ground=tint[sky_q*12+:12];
    wire [1:0] jid=x>=384 ? 2 : x>=192 ? 1 : 0;
    wire [9:0] u=jid==2 ? x-384 : jid==1 ? x-192 : x;
    wire night=sky==2;
    wire [11:0] sprite;
    traffic_art sprites(.clk(clk),.reset_n(reset_n),.frame_end(frame_end),.city(city),.night(night),
        .x(x),.y(y),.u(u),.walk_frames(walk_frames),.jid(jid),.anim(anim),.cars(cars),.moving(moving),
        .alert(alert),.offset(offset),.timer(timer),.fraction(fraction),.mode(mode),.la(la),.lb(lb),
        .pending(pending),.waiting(waiting),.sprite(sprite));

    function [11:0] bulb;
        input [9:0] dx,dy;
        input [3:0] r;
        input on;
        input [11:0] light,dark;
        reg [9:0] ax,ay;
        begin
            ax=dx[9] ? -dx : dx; ay=dy[9] ? -dy : dy;
            bulb=0;
            if(ax<=r && ay<=r && ax+ay<=r+(r>>1)) begin
                bulb=on ? light : dark;
                if(on && dx[9] && dy[9] && ax+ay<r) bulb=WHITE;
            end
        end
    endfunction
    wire [9:0] dx=city ? u : x<320 ? x : x-416;
    wire [9:0] dy=city ? (y<138 ? y-128 : y-150) : y-115;
    wire [2:0] led=city ? (y<138 ? ew[jid*3+:3] : ns[jid*3+:3]) : x<320 ? la : lb;
    wire [3:0] r=city ? 5 : 12;
    wire [11:0] red=bulb(dx-(city ? 59 : 40),dy,r,led[2],12'hf43,12'h522);
    wire [11:0] amber=bulb(dx-(city ? 76 : 74),dy,r,led[1],12'hfb3,12'h542);
    wire [11:0] green=bulb(dx-(city ? 93 : 108),dy,r,led[0],12'h2f9,12'h153);
    wire [11:0] lights=red|amber|green;
    wire [9:0] hx=x-32;
    wire [5:0] bar=hx/12;
    wire [3:0] within_bar=hx-bar*12;
    wire [7:0] sample=history[(47-bar)*8+:8];
    wire [7:0] bar_y=sample>126 ? 130 : 256-sample;
    wire [7:0] total={1'b0,qe}+{1'b0,qn};
    wire [9:0] qfill=160+(y<316 ? qe*5 : qn*4);
    // Sensor traces show 56 successive samples, one every six video frames.
    reg [223:0] mic_trace,acc_trace;
    reg [2:0] trace_count;
    always @(posedge clk) begin
        if(!reset_n || mute) begin mic_trace<=0;acc_trace<=0;trace_count<=0;end
        else if(frame_end && city) begin
            if(trace_count==5) begin
                mic_trace<={mic_trace[219:0],volume[7] ? 4'hf : volume[6:3]};
                acc_trace<={acc_trace[219:0],shock>=60 ? 4'hf : shock[5:2]};
                trace_count<=0;
            end else trace_count<=trace_count+1'b1;
        end
    end
    wire [9:0] tx=x<320 ? x-80 : x-376;
    wire [5:0] tbin=55-tx[7:2];
    wire [3:0] tvalue=x<320 ? mic_trace[{tbin,2'b0}+:4] : acc_trace[{tbin,2'b0}+:4];
    wire [9:0] trace_d=y<377 ? 376-y : y-377;
    wire [7:0] prior_sample=bar==0 ? sample : history[(48-bar)*8+:8];
    wire [7:0] prior_y=prior_sample>126 ? 130 : 256-prior_sample;
    // Weather is generated entirely from raster position and the frame index.
    wire [9:0] rain_y=y-anim*3;
    wire [9:0] rain_x=x+(y>>2)+{rain_y[7:5],2'b0};
    wire [9:0] snow_y=y-anim[11:1]-{x[8:5],3'b0};
    wire [9:0] snow_x=x+{snow_y[8:5],1'b0}+{2'b0,anim[5] ? ~anim[4:2] : anim[4:2]};
    wire rain=weather==1 && ((rain_x[4:0]==3 && rain_y[4:0]<7) ||
        (rain_x[5:0]==22 && rain_y[4:0]>=18 && rain_y[4:0]<22));
    wire flake=weather==2 && ((snow_x[4:0]<3 && snow_y[4:0]<3) ||
        (snow_x[5:0]==21 && snow_y[4:0]>=14 && snow_y[4:0]<16));
    wire [9:0] flow_x=x-(anim>>1);
    wire [9:0] cy=y<240 ? 239-y : y-240;
    wire [11:0] density_ew=qe>=24 ? 12'hf54 : qe>=10 ? 12'hfb5 : 12'h2d9;
    wire [11:0] density_ns=qn>=30 ? 12'hf54 : qn>=12 ? 12'hfb5 : 12'h2d9;
    wire [2:0] east_light=ew[jid*3+:3];
    wire [2:0] south_light=ns[jid*3+:3];
    wire [9:0] spot_y=y<240 ? 201-y : y-276;
    wire [9:0] spot_x=u<128 ? 105-u : u-150;
    wire [2:0] near_light=(u<128)^(y<240) ? east_light : south_light;
    wire [11:0] spot=near_light[0] ? 12'h4fa : near_light[1] ? 12'hfd5 : 12'hf54;
    wire [9:0] tx1=x-56,tx2=x-239;
    wire [9:0] intensity=volume>128 ? 128 : volume;
    wire [9:0] vibration=shock>128 ? 128 : shock;
    wire blocked=alert==5 || alert==7;
    wire [11:0] status_color=blocked ? 12'hf55 : (alert==1 || alert==2 || alert==6) ? GOLD :
        alert==4 ? BLUE : AQUA;
    reg [11:0] panel,art;
    reg [11:0] panel_q,art_q;
    reg fog_q;
    wire single_edit=mode==3 || mode==7;
    wire selected=single_edit && (edit_b==(x>=320));
    always @* begin
        // Zero is transparent in the overlay layers.
        panel=0; art=0;
        if(rain) art=night ? 12'h479 : 12'hacf;
        if(flake) art=12'heff;
        if(city) begin
            if(heat && !blocked) begin
                if((u>=106 && u<110 || u>=146 && u<150) && (y<208 || y>=272)) art=density_ns;
                if((y>=206 && y<210 || y>=270 && y<274) && (u<106 || u>=150)) art=density_ew;
            end
            if(wave && alert==0 && cy<6 && flow_x[4:0]+cy>=14 && flow_x[4:0]+cy<18)
                art=east_light[0] ? 12'h5fc : 12'h789;
            if(alert==4 && (y==230 || y==249)) art=(anim[3]^x[4]) ? 12'h37f : 12'hfff;
            if(alert==3 && (u>=108 && u<114 || u>=138 && u<144) && y>=212 && y<269 && y[2:0]<4) art=AQUA;
            if(spot_x<=6 && spot_y<=8) art=BG;
            if(spot_x>=1 && spot_x<=5 && spot_y>=2 && spot_y<=6) art=spot;
            if(night && (spot_x==0 || spot_x==6) && spot_y>1 && spot_y<7) art=spot;
            if(wave && alert==0 && ((slot==4 || slot==5) && jid==1 ||
                (slot==10 || slot==11) && jid==2 || (slot>=30 && jid==0)) && spot_x<8 && spot_y==9) art=AQUA;
            if(sprite!=0) art=sprite;
            if(!page && u>=7 && u<=103 && y>=87 && y<=164) begin
                panel=INK;
                if(y<=90) panel=east_light[0] ? AQUA : south_light[0] ? BLUE : GOLD;
                if(y==115) panel=12'h345;
                if(y>118 && y<161 && u>50 && u<=100) panel=BG;
                if(lights!=0) panel=lights;
            end
            if(page) begin
                panel=BG;
                if(x>=16 && x<624 && y>=84 && y<271) panel=INK;
                if(x>=32 && x<608 && y>=128 && y<=256) begin
                    if(y[4:0]==0 || hx[5:0]==0) panel=12'h245;
                    if(within_bar<9 && y>=bar_y && y<256)
                        panel=bar==47 ? GOLD : y<bar_y+3 ? AQUA : y<206 ? 12'h3cb : 12'h289;
                    if(bar==47 && y==256) panel=GOLD;
                    if(y==bar_y || (within_bar==0 && ((y<=bar_y && y>=prior_y) || (y>=bar_y && y<=prior_y))))
                        panel=bar==47 ? GOLD : AQUA;
                end
                if(x>=16 && x<624 && y>=276 && y<352) panel=INK;
                if(x>=160 && x<560 && (y>=286 && y<299 || y>=324 && y<337)) begin
                    panel=x<qfill ? (y<316 ? AQUA : BLUE) : 12'h345;
                    if(x[3:0]==0) panel=INK;
                end
                if(x>=564 && x<610 && y>=287 && y<300) panel=density_ew;
                if(x>=564 && x<610 && y>=325 && y<338) panel=density_ns;
                if(tx<224 && y>=359 && y<395) begin
                    panel=INK;
                    if(tx[3:0]==0 || trace_d==0) panel=12'h245;
                    if(tx[1:0]!=3 && trace_d<=tvalue && !mute && (x<320 || online)) panel=x<320 ? AQUA : GOLD;
                end
            end
            if(!fullscreen) begin
                if(y<74 || y>=404) panel=BG;
                if(y>=38 && y<74 || y>=404 && y<441) panel=INK;
                if(y==73 || y==404) panel=12'h38a;
                if(y>=14 && y<27 && x>=15 && x<29) panel=AQUA;
                if(y>=18 && y<23 && x>=19 && x<25) panel=BG;
                if(y>=418 && y<=432 && !mute) begin
                    if(tx1<128 && tx1[2:0]<6) panel=tx1<intensity ? AQUA : DIM;
                    if(tx2<128 && tx2[2:0]<6 && online) panel=tx2<vibration ? GOLD : DIM;
                end
            end
            if((!fullscreen || alert!=0 || waiting || priority_wait) && y>=5 && y<35 && x>=404 && x<629) begin
                panel=blocked ? 12'h622 : 12'h134;
                if(x<409) panel=status_color;
            end
            if(blocked) begin
                if(x<5 || x>=635 || y<5 || y>=475) panel=anim[4] ? 12'hf44 : 12'h943;
                if(x>=154 && x<486 && y>=185 && y<286) begin
                    panel=12'h412;
                    if(y<191 || y>=281) panel=12'hf54;
                    if(y>=244 && y<281) panel=12'h723;
                    if(y>203 && y<231 && x>=212 && x<220 && (y<222 || y>=225)) panel=GOLD;
                end
            end
        end else begin
            if(sprite!=0) art=sprite;
            if(dx>=12 && dx<212) begin
                if(y>=62 && y<145) begin
                    panel=INK;
                    if(y<67) panel=selected ? GOLD : x<320 ? AQUA : BLUE;
                    if(y>=98 && y<133 && dx>21 && dx<127) panel=BG;
                    if(lights!=0) panel=lights;
                end
                if(y>=333 && y<406) begin
                    panel=INK;
                    if(dx<17) panel=x<320 ? (pending ? GOLD : AQUA) : BLUE;
                    if(y==368) panel=12'h345;
                end
            end
            if(y<48 || y>=428) panel=BG;
            if(y==47 || y==428) panel=12'h38a;
            if(y>=14 && y<35 && x>=14 && x<35) panel=12'h175;
            if(y>=14 && y<35 && x>=14 && x<35 && (x>=22 && x<27 || y>=22 && y<27)) panel=AQUA;
            if(y>=8 && y<40 && x>=432 && x<628) begin
                panel=mode==4 ? 12'h622 : INK;
                if(x<437) panel=mode==4 ? 12'hf54 : single_edit ? GOLD : AQUA;
            end
        end
    end
    always @(posedge clk) begin
        panel_q<=panel;
        art_q<=art;
        fog_q<=weather==3;
    end
    function [11:0] blend;
        input [11:0] below,above;
        input [1:0] weight;
        integer k;
        reg [5:0] value;
        begin
            blend=below;
            for(k=0;k<3;k=k+1) begin
                case(weight)
                    1: value=below[k*4+:4]*3+above[k*4+:4]+2;
                    2: value=below[k*4+:4]+above[k*4+:4]*3+2;
                    3: value=above[k*4+:4]*4;
                    default: value=below[k*4+:4]*4;
                endcase
                blend[k*4+:4]=value[5:2];
            end
        end
    endfunction
    wire [11:0] map_color=art_q!=0 ? art_q : ground;
    wire [11:0] pixel=panel_q!=0 ? panel_q : fog_q ? blend(map_color,12'hdef,1) : map_color;
    always @* color=blend(pixel,paint,alpha);
endmodule
