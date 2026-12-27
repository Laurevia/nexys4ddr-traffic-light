`timescale 1ns/1ps
module stretch;
    reg clk=0,rst=0,fast=0,frame_end=0;
    wire [8:0] ew,ns;
    wire [351:0] cars;
    wire [175:0] moving;
    wire [15:0] exits;
    wire [6:0] qa,qb;
    integer frame=0,admit=0,i,occupied,interval=0,prev=0,j;
    reg [31:0] seed=17;
    reg walk=0,siren=0,stop=0;
    city_controller dut(.clk(clk),.reset_n(rst),.frame_end(frame_end),.fast(fast),
        .stop(stop),.clap_event(walk),.siren_event(siren),.quake_event(1'b0),.center(1'b0),
        .add_ew(1'b0),.add_ns(1'b0),.ew(ew),.ns(ns),.cars(cars),.moving(moving),
        .passed(exits),.q_ew(qa),.q_ns(qb));
    always #2 clk=~clk;
    initial begin
        repeat(4) @(negedge clk); rst=1;
        for(frame=0;frame<40000;frame=frame+1) begin
            @(negedge clk);
            fast=frame%5000>3300;
            walk=frame%4700==4699;
            siren=frame%9900==5700;
            stop=frame%8500>=8450;
            frame_end=1; #1;
            if(dut.commit) begin
                admit=admit+dut.new_ew+dut.new_ns;
                for(i=0;i<176;i=i+1)
                    if(moving[i]) begin
                        if(cars[i*2+:2]==0) $fatal(1,"empty move");
                        if(i!=39 && i!=79 && !(i>=80 && i%16==15) && cars[i*2+2+:2]!=0)
                            $fatal(1,"rear-end at cell %d",i);
                    end
            end
            @(negedge clk); frame_end=0;
            for(j=0;j<3;j=j+1) begin
                if(ew[3*j+:3]!=4 && ns[3*j+:3]!=4) $fatal(1,"light conflict");
                if((cars[14+24*j+:4]!=0 || cars[142-24*j+:4]!=0) &&
                   (cars[174+64*j+:4]!=0 || cars[206+64*j+:4]!=0))
                    $fatal(1,"intersection occupied by both axes");
            end
            if(dut.subframe==0) begin
                occupied=0;
                for(i=0;i<176;i=i+1) if(cars[i*2+:2]!=0) occupied=occupied+1;
                if(occupied+exits!=admit) $fatal(1,"vehicle conservation");
            end
            if(frame%5000==4999) begin
                if(exits==prev) $fatal(1,"no flow");
                prev=exits;
            end
        end
        $display("STRESS_PASS frames=%d arrivals=%d exits=%d",frame,admit,exits);
        $finish;
    end
endmodule
