`timescale 1ns/1ps
module traffic_city_sim;
    reg clk=0,reset_n=0,frame_end=0,stop=0,clap=0,siren=0,quake=0,center=0,left=0,right=0;
    reg up=0,setup=0,sw2=0,passed=0;
    wire city;
    wire [8:0] ew,ns;
    wire [3:0] alert;
    wire [4:0] slot,timer;
    wire [351:0] cars;
    wire [15:0] exits;
    wire [5:0] split_e,split_n;
    wire [6:0] qe,qn;
    wire [383:0] history;
    wire pending,priority_wait;
    integer i,admitted=0,live,frames=0,high=0,low=26;
    always #5 clk=~clk;
    mode_toggle select_mode(clk,reset_n,frame_end,up,setup,sw2,city);
    city_controller dut(.clk(clk),.reset_n(reset_n),.frame_end(frame_end),.fast(1'b1),
        .stop(stop),.clap_event(clap),.siren_event(siren),.quake_event(quake),
        .center(center),.add_ew(left),.add_ns(right),.ew(ew),.ns(ns),.cars(cars),
        .passed(exits),.alert(alert),.slot(slot),.timer(timer),.predict_ew(split_e),
        .predict_ns(split_n),.q_ew(qe),.q_ns(qn),.history(history),
        .walk_pending(pending),.priority_pending(priority_wait));
    task check;
        input condition;
        input [399:0] message;
        begin
            if(condition!==1'b1) begin
                $display("FAIL %s frame=%d",message,frames);
                $finish;
            end
        end
    endtask
    task tick;
        input integer n;
        integer f;
        begin
            for(f=0;f<n;f=f+1) begin
                @(negedge clk); frame_end=1; #1;
                if(dut.commit) admitted=admitted+dut.new_ew+dut.new_ns;
                @(negedge clk); frame_end=0; frames=frames+1;
                for(i=0;i<3;i=i+1) begin
                    check(ew[3*i+:3]==4 || ns[3*i+:3]==4,"conflicting lamps");
                    if(alert==3 || alert==5 || alert==7)
                        check(ew==9'o444 && ns==9'o444,"all red");
                end
                check(split_e+split_n==26 && split_e>=7 && split_e<=19,"invalid prediction");
                if(split_e>high) high=split_e;
                if(split_e<low) low=split_e;
                if(dut.subframe==0) begin
                    live=0;
                    for(i=0;i<176;i=i+1) if(cars[2*i+:2]!=0) live=live+1;
                    check(live+exits==admitted,"vehicle lost or duplicated");
                end
            end
        end
    endtask
    initial begin
        repeat(5) @(negedge clk); reset_n=1;
        tick(2); check(!city && ew[2:0]==1 && ew[5:3]==4,"boot");
        up=1; setup=1; tick(1); check(!city,"edit must not toggle");
        setup=0; tick(1); up=0; check(city,"button entry");
        sw2=1; tick(1); check(!city,"dedicated switch return");
        sw2=0; tick(1); check(city,"switch entry");
        up=1; tick(1); up=0; check(!city,"button return");
        tick(188); check(slot==6 && ew[5:3]==1 && ew[8:6]==4,"wave +6s");
        tick(180); check(slot==12 && ew[8:6]==1,"wave +12s");
        left=1; tick(1); left=0; tick(1200);
        right=1; tick(1); right=0; tick(1200);
        check(history!=0 && exits!=0 && high>13 && low<13,"demand response and statistics");
        $display("NETWORK_PASS admitted=%d exited=%d splits=%d..%d",admitted,exits,low,high);
        clap=1; tick(1); clap=0; check(pending,"clap retained");
        tick(125); check(alert==3,"protected walk");
        siren=1; tick(1); siren=0; check(alert==3 && priority_wait,"protect active walk");
        tick(270); check(alert==4 && ew==9'o111 && ns==9'o444,"ambulance");
        tick(360); check(alert==1 || alert==2,"priority ends safely");
        tick(100); check(alert==0,"normal recovery");
        quake=1; siren=1; tick(1); quake=0; siren=0;
        tick(660); check(alert==7,"quake latches");
        center=1; tick(1); center=0; check(alert==6,"manual recovery");
        tick(96); check(alert==0,"quake recovery");
        stop=1; tick(1); check(alert==5,"switch stop");
        stop=0; tick(1); check(alert==6,"switch recovery");
        passed=1;
        $display("TRAFFIC_CITY_CONTROLLER_PASS");
        #20 $finish;
    end
endmodule
