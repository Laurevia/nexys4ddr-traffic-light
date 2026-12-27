`timescale 1ns/1ps
// ADXL362, mode 0 SPI, 787.5 kHz with a 25.2 MHz system clock.
// Read PARTID, enable measurement, then burst-read 8-bit signed X/Y/Z.
module city_accel #(
    parameter START_DELAY=504000, SAMPLE_DELAY=250720, HALF_DIV=16
)(
    input wire clk,reset_n,acl_miso,
    output reg acl_sclk,acl_csn,quake_event,online,
    output wire acl_mosi,
    output reg [7:0] vibration
);
    (* ASYNC_REG="TRUE" *) reg meta,sdi;
    reg [19:0] delay_count;
    reg [5:0] bits;
    reg [4:0] divider;
    reg [1:0] stage;
    reg [39:0] tx;
    reg [23:0] rx,prior;
    reg [3:0] warm;
    reg [4:0] window_count;
    reg [1:0] hits;
    assign acl_mosi=tx[39];
    function [8:0] delta;
        input [7:0] a,b;
        reg signed [8:0] d;
        begin
            d=$signed({a[7],a})-$signed({b[7],b});
            delta=d<0 ? -d : d;
        end
    endfunction
    wire [9:0] impact=delta(rx[23:16],prior[23:16])+delta(rx[15:8],prior[15:8])+delta(rx[7:0],prior[7:0]);
    always @(posedge clk) begin
        meta<=acl_miso; sdi<=meta;
        quake_event<=0;
        if(!reset_n) begin
            acl_csn<=1; acl_sclk<=0; delay_count<=START_DELAY;
            tx<=0; rx<=0; prior<=0; bits<=0; divider<=0; stage<=0;
            vibration<=0; warm<=0; window_count<=0; hits<=0; online<=0;
        end else if(acl_csn) begin
            if(delay_count!=0) delay_count<=delay_count-1'b1;
            else begin
                acl_csn<=0; divider<=HALF_DIV-1;
                bits<=stage==2 ? 40 : 24;
                case(stage)
                    0: tx<=40'h0b02000000;
                    1: tx<=40'h0a2d020000;
                    default: tx<=40'h0b08000000;
                endcase
            end
        end else if(divider!=0) divider<=divider-1'b1;
        else begin
            divider<=HALF_DIV-1;
            acl_sclk<=~acl_sclk;
            if(!acl_sclk) rx<={rx[22:0],sdi};
            else if(bits!=1) begin bits<=bits-1'b1; tx<={tx[38:0],1'b0}; end
            else begin
                acl_csn<=1;
                delay_count<=SAMPLE_DELAY;
                if(stage==0) begin
                    if(rx[7:0]==8'hf2) stage<=1;
                end else if(stage==1) begin
                    stage<=2; delay_count<=START_DELAY;
                end else begin
                    prior<=rx;
                    if(warm<10) warm<=warm+1'b1;
                    else begin
                        online<=1;
                        vibration<=impact>255 ? 255 : impact[7:0];
                        // Three impulses within 200 ms reject an isolated tap.
                        if(window_count!=0) window_count<=window_count-1'b1;
                        if(impact>=18) begin
                            if(window_count==0) begin hits<=1; window_count<=20; end
                            else if(hits==2) begin quake_event<=1; hits<=0; window_count<=0; end
                            else hits<=hits+1'b1;
                        end
                    end
                end
            end
        end
    end
endmodule
