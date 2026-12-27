`timescale 1ns/1ps
// A repeating color code detects a one-pixel skew in active video and blanking.
module video_sim;
    reg clk=0, ready=0;
    wire [9:0] x,y;
    wire [11:0] rgb;
    wire hs,vs,frame_end;
    reg [11:0] dot_color;
    vga_640x480 scan(clk,ready,dot_color,x,y,frame_end,rgb,hs,vs);
    always @(posedge clk) dot_color<={y[5:0],x[5:0]}^12'h6b5;
    always #1 clk=~clk;
    integer n,u,v;
    reg [11:0] ref_pixel;
    initial begin
        repeat(3) @(negedge clk); ready=1;
        @(negedge clk);
        for(n=0;n<840000;n=n+1) begin
            @(negedge clk);
            u=n%800;v=(n/800)%525;
            ref_pixel=u<640 && v<480 ? {v[5:0],u[5:0]}^12'h6b5 : 0;
            if(rgb!==ref_pixel || hs!==(u<656 || u>=752) || vs!==(v<490 || v>=492))
                $fatal(1,"video mismatch at %0d %0d",u,v);
        end
        $display("VGA_SYNC_PASS 2 frames, 640x480, 800x525 total"); $finish;
    end
endmodule
