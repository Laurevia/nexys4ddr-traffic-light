`timescale 1ns/1ps
// Two-stage CIC, signed PDM at 2.52 MHz -> 15750 PCM samples/s.
// Left channel drives on the falling edge. Sample near the end of the low phase.
module city_audio(
    input wire clk,reset_n,mic_data,
    output wire mic_clk,mic_lrsel,clap_event,siren_event,
    output wire [7:0] level
);
    (* ASYNC_REG="TRUE" *) reg meta,sync;
    reg [3:0] div;
    reg [7:0] count;
    reg signed [23:0] acc1,acc2,prev1,prev2;
    wire signed [23:0] diff=acc2-prev1;
    wire signed [23:0] sample=diff-prev2;
    wire strobe=div==4 && count==159;
    assign mic_clk=div>=5;
    assign mic_lrsel=0;
    always @(posedge clk) begin
        meta<=mic_data; sync<=meta;
        if(!reset_n) begin
            div<=0; count<=0; acc1<=0; acc2<=0; prev1<=0; prev2<=0;
        end else begin
            div<=div==9 ? 0 : div+1'b1;
            if(div==4) begin
                acc1<=sync ? acc1+1'b1 : acc1-1'b1;
                acc2<=acc2+acc1;
                count<=strobe ? 0 : count+1'b1;
                if(strobe) begin prev1<=acc2; prev2<=diff; end
            end
        end
    end
    city_sound detect(.clk(clk),.reset_n(reset_n),.valid(strobe),.pcm(sample[15:0]),
        .clap_event(clap_event),.siren_event(siren_event),.level(level));
endmodule

// 320-sample windows, square-wave quadrature detection at bins 16 and 24.
// A siren needs three alternating sustained notes, never a single loud sound.
module city_sound(
    input wire clk,reset_n,valid,
    input wire signed [15:0] pcm,
    output reg clap_event,siren_event,
    output reg [7:0] level
);
    reg signed [24:0] dc;
    wire signed [17:0] audio=$signed(pcm)-(dc>>>8);
    wire [17:0] magnitude=audio<0 ? -audio : audio;
    reg [8:0] index;
    reg [5:0] p1,p2;
    reg signed [25:0] a,b,c,d;
    reg [25:0] energy;
    reg [17:0] peak;
    reg block_done;
    function [25:0] absolute;
        input signed [25:0] x;
        begin absolute=x<0 ? -x : x; end
    endfunction
    wire [26:0] low=absolute(a)+absolute(b);
    wire [26:0] high=absolute(c)+absolute(d);
    wire strong=energy>5000;
    wire [1:0] tone = strong && low>energy*3/4 && low>high*2 ? 1 :
                      strong && high>energy*3/4 && high>low*2 ? 2 : 0;
    reg [1:0] candidate,last_tone,notes;
    reg [6:0] age,lockout;
    reg [4:0] run_length,warm;
    reg [3:0] pulse_age;
    reg [17:0] floor_peak;
    reg [1:0] quiet;
    always @(posedge clk) begin
        clap_event<=0; siren_event<=0;
        block_done<=0;
        if(!reset_n) begin
            dc<=0; index<=0; p1<=0; p2<=0; a<=0; b<=0; c<=0; d<=0;
            energy<=0; peak<=0; level<=0; warm<=0;
            candidate<=0; last_tone<=0; notes<=0; age<=0; lockout<=0; run_length<=0;
            pulse_age<=0; floor_peak<=80; quiet<=0;
        end else if(valid) begin
            dc<=dc+audio;
            p1<=p1>=38 ? p1-38 : p1+2;
            p2<=p2>=37 ? p2-37 : p2+3;
            a<=p1<20 ? a+audio : a-audio;
            b<=p1>=10 && p1<30 ? b+audio : b-audio;
            c<=p2<20 ? c+audio : c-audio;
            d<=p2>=10 && p2<30 ? d+audio : d-audio;
            energy<=energy+magnitude;
            if(magnitude>peak) peak<=magnitude;
            if(index==319) begin block_done<=1; index<=0; end
            else index<=index+1'b1;
        end else if(block_done) begin
            a<=0; b<=0; c<=0; d<=0; energy<=0; peak<=0;
            level<=peak>4080 ? 255 : peak[11:4];
            if(warm<25) warm<=warm+1'b1;
            if(lockout!=0) lockout<=lockout-1'b1;
            if(pulse_age==0) floor_peak<=floor_peak-(floor_peak>>4)+(peak>>4);
            if(warm==25 && lockout==0) begin
                if(pulse_age==0) begin
                    if(peak>380 && peak>floor_peak*4 && tone==0) pulse_age<=1;
                end else if(tone!=0 || pulse_age>=7) begin pulse_age<=0; quiet<=0; end
                else begin
                    pulse_age<=pulse_age+1'b1;
                    if(peak<floor_peak*2+180) begin
                        if(quiet==1) begin
                            clap_event<=1; lockout<=35; pulse_age<=0; quiet<=0;
                        end else quiet<=quiet+1'b1;
                    end else quiet<=0;
                end
                if(age!=0) age<=age-1'b1;
                else begin notes<=0; last_tone<=0; end
                if(tone!=candidate || tone==0) begin candidate<=tone; run_length<=1; end
                else if(run_length<5) begin
                    run_length<=run_length+1'b1;
                    if(run_length==4 && tone!=last_tone) begin
                        age<=60; last_tone<=tone;
                        if(notes==2 && age!=0) begin
                            siren_event<=1; lockout<=100; notes<=0; last_tone<=0; age<=0;
                        end else notes<=age==0 ? 1 : notes+1'b1;
                    end
                end
            end else begin candidate<=0; run_length<=0; end
        end
    end
endmodule
