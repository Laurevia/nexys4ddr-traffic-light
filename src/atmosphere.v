`timescale 1ns/1ps
// Effects sampled at vertical blank. Demo cues are one-shot events presented
// to the normal request queue, never to the lamp drivers.
module atmosphere(input wire clk,reset_n,frame_end,city,
    input wire [7:0] options,input wire [3:0] alert,
    output reg [5:0] show_sec,output wire show_pulse,
    output wire [1:0] sky,weather,output reg [11:0] anim,
    output wire wave,heat,full);
    reg [5:0] second_frames,day_frames,day;
    wire demo=options[7] && city;
    wire paused=alert==7 || alert==5;
    assign show_pulse=demo && !paused && second_frames==59;
    always @(posedge clk) begin
        if(!reset_n) begin
            day_frames<=0; day<=0; second_frames<=0; show_sec<=0; anim<=0;
        end else if(frame_end) begin
            anim<=anim+1'b1;
            if(!options[1]) begin day_frames<=0; day<=0; end
            else if(day_frames==59) begin day_frames<=0; day<=day==59 ? 0 : day+1'b1; end
            else day_frames<=day_frames+1'b1;
            if(!options[7]) begin show_sec<=0; second_frames<=0; end
            else if(city && !paused) begin
                if(show_pulse) begin show_sec<=show_sec==59 ? 0 : show_sec+1'b1; second_frames<=0; end
                else second_frames<=second_frames+1'b1;
            end
        end
    end
    wire [5:0] tod=demo ? show_sec : day;
    assign sky=(demo || options[1]) ? (tod<18 ? 0 : tod<25 ? 1 : tod<48 ? 2 : 3) : {options[0],1'b0};
    assign weather=demo ? (show_sec<12 ? 0 : show_sec<23 ? 1 : show_sec<39 ? 0 : show_sec<47 ? 2 : 0) : options[3:2];
    assign wave=options[4] || (demo && show_sec<25);
    assign heat=options[5] || (demo && show_sec>=39 && show_sec<46);
    assign full=options[6] && city && !demo;
endmodule
