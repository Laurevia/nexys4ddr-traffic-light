`timescale 1ns/1ps
// Sample the RTL pixel pipeline with a real controller and compressed blanking.
module shots;
    reg clk=0, rst=0, tick=0, city=1, page=0;
    reg [9:0] x=0,y=0;
    reg [1:0] sky=0,weather=0;
    reg [11:0] anim=0;
    reg wave=0,heat=0,full=0,quake=0,clap=0,siren=0;
    wire [11:0] pixel;
    wire [8:0] ew,ns;
    wire [351:0] cars;
    wire [175:0] moving;
    wire [3:0] offset,alert;
    wire [4:0] timer,slot,fraction;
    wire [6:0] qa,qb;
    wire [15:0] passed;
    wire [383:0] history;
    wire [7:0] peak;
    wire [5:0] a,b;
    wire walk,priority_wait;
    city_controller net(clk,rst,tick && city,1'b1,1'b0,clap,siren,quake,1'b0,1'b0,1'b0,
        ew,ns,cars,moving,offset,qa,qb,passed,history,peak,a,b,alert,timer,walk,priority_wait,slot,fraction);
    reg setup=0,save=0,up=0,adaptive=0,left=0,manual=0,emergency=0;
    wire [2:0] mode,la,lb;
    wire [5:0] ta,tb,na,nb,special;
    wire [6:0] ca,cb;
    wire pending,edit_b;
    wire [9:0] walk_frames;
    traffic_controller basic(clk,rst,tick && !city,manual,1'b0,setup,emergency,adaptive,
        left,1'b0,up,1'b0,save,mode,la,lb,ta,tb,ca,cb,na,nb,pending,edit_b,special,walk_frames);
    wire [7:0] mic_sample={1'b0,anim[6:0]^anim[8:2]};
    wire [7:0] acc_sample={3'b0,anim[5:1]^anim[7:3]};
    city_scene scene(clk,rst,tick,city,page,1'b1,1'b0,1'b1,walk,priority_wait,x,y,
        alert,offset,timer,slot,fraction,ew,ns,cars,moving,qa,qb,passed,history,peak,mic_sample,acc_sample,
        a,b,mode,la,lb,ta,tb,na,nb,special,ca,cb,pending,edit_b,walk_frames,
        sky,weather,anim,wave,heat,full,1'b0,pixel);
    task cycle;
        begin #1 clk=1; #1 clk=0; end
    endtask
    task frames;
        input integer count;
        integer k;
        begin
            tick=1;
            for(k=0;k<count;k=k+1) begin cycle;anim=anim+1'b1;end
            tick=0;
        end
    endtask
    integer out,col,row;
    task draw;
        input string file_name;
        begin
            repeat(40) cycle;
            out=$fopen(file_name,"wb");
            if(out==0) $fatal(1,"file open failed");
            for(row=0;row<480;row=row+1) begin
                y=row[9:0];
                for(col=0;col<640;col=col+1) begin
                    x=col[9:0]; cycle;
                    if(^pixel===1'bx) $fatal(1,"pixel %d,%d is X",x,y);
                    $fwrite(out,"%c%c%c",{2{pixel[11:8]}},{2{pixel[7:4]}},{2{pixel[3:0]}});
                end
            end
            $fclose(out);
            $display("SHOT %s",file_name);
        end
    endtask
    integer sequence_index,idx;
    task sequence_frames;
        input integer count;
        begin
            for(idx=0;idx<count;idx=idx+1) begin
                draw($sformatf("clip%03d.rgb",sequence_index));
                frames(5);
                sequence_index=sequence_index+1;
            end
        end
    endtask
    initial begin
        repeat(4) cycle; rst=1; frames(1705);
        draw("map.rgb");page=1;draw("data.rgb");page=0;
        city=0;frames(1);draw("single.rgb");frames(371);draw("turn.rgb");
        setup=1;frames(1);up=1;frames(1);up=0;draw("setup.rgb");
        save=1;frames(1);save=0;draw("saved.rgb");setup=0;frames(122);
        adaptive=1;left=1;frames(5);left=0;draw("flow.rgb");
        manual=1;frames(124);draw("manual.rgb");emergency=1;frames(1);draw("stop.rgb");
        emergency=0;manual=0;adaptive=0;frames(5);draw("clear.rgb");frames(120);
        save=1;frames(1);save=0;frames(1330);if(mode!=6) $fatal(1,"walk single");
        draw("single_walk.rgb");city=1;
        sky=2; wave=1;draw("night.rgb");
        wave=0; weather=1;clap=1;frames(1);clap=0;frames(228);
        if(alert!=3) $fatal(1,"walk failed");
        draw("walk.rgb");
        weather=0;siren=1;frames(1);siren=0;frames(312);
        if(alert!=4) $fatal(1,"medic failed");
        draw("rescue.rgb");
        frames(500);sky=1;full=1;weather=2;heat=1;draw("snow.rgb");
        full=0;weather=0;heat=0;quake=1;frames(1);quake=0;draw("quake.rgb");
        if($test$plusargs("animation")) begin
            rst=0;repeat(4) cycle;rst=1;
            sequence_index=0;
            city=0;sky=0;frames(312);sequence_frames(23);
            city=1;sky=0;wave=1;frames(1890);sequence_frames(30);
            wave=0;clap=1;frames(1);clap=0;frames(119);
            sky=1;weather=1;sequence_frames(38);
            sky=2;weather=0;siren=1;frames(1);siren=0;
            for(idx=0;idx<440 && alert!=4;idx=idx+1) frames(1);
            if(alert!=4) $fatal(1,"rescue sequence");
            sequence_frames(72);
            page=1;sequence_frames(24);
        end
        $display("V4_FRAMES_PASS"); $finish;
    end
endmodule
