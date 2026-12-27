`timescale 1ns/1ps
// Icarus-only, no Vivado clock libraries needed. Shorten only scan timing.
// Drive the real pins through both synchronizers, debouncers and frame logic.
module BUFG(input I, output O);
    assign O=I;
endmodule
module MMCME2_BASE #(
    parameter real CLKIN1_PERIOD=10.0, CLKFBOUT_MULT_F=1.0, CLKOUT0_DIVIDE_F=1.0,
    parameter integer DIVCLK_DIVIDE=1
)(input CLKIN1, RST, PWRDWN, CLKFBIN,
  output CLKFBOUT, CLKOUT0, LOCKED, CLKFBOUTB, CLKOUT0B, CLKOUT1, CLKOUT1B,
  CLKOUT2, CLKOUT2B, CLKOUT3, CLKOUT3B, CLKOUT4, CLKOUT5, CLKOUT6);
    assign CLKFBOUT=CLKIN1;
    assign CLKOUT0=CLKIN1;
    assign LOCKED=1;
endmodule
module panel_sim;
    reg clk=0, rst=0;
    reg [15:0] sw=0;
    integer k,saw_walk=0,saw_medic=0,saw_graph=0,saw_heat=0;
    reg [5:0] checkpoint;
    reg [4:0] keys=0;
    wire [2:0] e,n;
    wire city,walking,request;
    reg [5:0] freeze_time;
    reg [4:0] freeze_cycle;
    always #5 clk=~clk;
    traffic_city_top dut(
        .CLK100MHZ(clk),.CPU_RESETN(rst),.SW0(sw[0]),.SW1(sw[1]),.SW2(sw[2]),
        .SW3(sw[3]),.SW4(sw[4]),.SW5(sw[5]),.SW6(sw[6]),.SW7(sw[7]),
        .SW8(sw[8]),.SW9(sw[9]),.SW10(sw[10]),.SW11(sw[11]),.SW12(sw[12]),.SW13(sw[13]),.SW14(sw[14]),.SW15(sw[15]),
        .BTNL(keys[4]),.BTNR(keys[3]),.BTNU(keys[2]),.BTND(keys[1]),.BTNC(keys[0]),
        .M_DATA(1'b0),.ACL_MISO(1'b0),.EW_LAMPS(e),.NS_LAMPS(n),
        .LED6(city),.LED7(walking),.LED8(request));
    defparam dut.panel.SAMPLE_DIV=2;
    defparam dut.extra_panel.SAMPLE_DIV=2;
    defparam dut.style_panel.SAMPLE_DIV=2;
    defparam dut.display_panel.SAMPLE_DIV=2;
    reg [3:0] short_frame=0;
    always @(negedge clk) short_frame<=short_frame+1;
    wire pulse=short_frame==15;
    initial force dut.frame_end=pulse;
    task frames;
        input integer count;
        begin repeat(count) begin @(posedge dut.frame_end); @(negedge dut.frame_end); end #1; end
    endtask
    task push;
        input [4:0] k;
        begin keys=k; frames(4); keys=0; frames(3); end
    endtask
    initial begin
        repeat(10) @(negedge clk); rst=1;
        frames(5);
        if(city!==0 || e!==1 || n!==4 || dut.time_a!==20) $fatal(1,"initial Plus state");
        sw[3]=1; frames(4);
        push(4); push(1);
        if(city!==0 || dut.next_a!==21 || dut.mode!==7) $fatal(1,"old settings changed");
        sw[3]=0; frames(125);
        keys=4; frames(2);
        if(!city) $fatal(1,"no city");
        freeze_time=dut.time_a;
        frames(150);
        if(!city || dut.time_a!==freeze_time) $fatal(1,"held key repeated, or Plus did not freeze");
        keys=0; frames(3);
        push(2);
        if(!dut.network.page) $fatal(1,"analysis");
        push(2);
        if(dut.network.page) $fatal(1,"back to map");
        force dut.network.clap=1;
        @(negedge clk); @(negedge clk); release dut.network.clap;
        frames(3);
        if(!request) $fatal(1,"lost pulse");
        frames(245);
        if(!walking || e!=4 || n!=4) $fatal(1,"walk");
        sw[4]=1; frames(3);
        if(dut.network.status!==5 || e!=4 || n!=4) $fatal(1,"manual stop");
        sw[4]=0; frames(190);
        sw[7]=1; frames(4);
        force dut.network.quake=1; frames(2); release dut.network.quake;
        if(dut.network.status!==0) $fatal(1,"mute");
        sw[7]=0; frames(4);
        force dut.network.quake=1; frames(2); release dut.network.quake;
        if(dut.network.status!==7 || e!=4 || n!=4) $fatal(1,"quake");
        push(1); frames(185); push(4);
        if(city || dut.next_a!=21 || dut.pending) $fatal(1,"Plus restore");
        check_countdowns;
        freeze_cycle=dut.network.slot;
        frames(120);
        if(dut.network.slot!==freeze_cycle) $fatal(1,"city was not suspended");
        sw[2]=1; frames(3);
        if(!city) $fatal(1,"dedicated switch");
        rst=0; repeat(15) @(negedge clk); rst=1; frames(8);
        if(city || dut.next_a!=20) $fatal(1,"reset");
        sw[8]=1;frames(5);
        if(dut.sky!==2 || city) $fatal(1,"SW8 night");
        sw[9]=1;frames(5);
        if(dut.sky!==0) $fatal(1,"SW9 cycle starts in daylight");
        frames(1080);
        if(dut.sky!==1) $fatal(1,"dusk");
        frames(420);
        if(dut.sky!==2) $fatal(1,"night");
        frames(1380);
        if(dut.sky!==3) $fatal(1,"dawn");
        frames(720);
        if(dut.sky!==0) $fatal(1,"day");
        sw[9:8]=0;
        for(k=0;k<4;k=k+1) begin
            sw[11:10]=k;frames(5);
            if(dut.weather!==k[1:0]) $fatal(1,"weather combination");
        end
        sw=0;push(4);
        sw[14:12]=7;frames(5);
        if(!dut.wave || !dut.heat || !dut.full) $fatal(1,"visual overlays");
        sw[14:12]=0;sw[7]=1;sw[15]=1;frames(5);
        if(!dut.demo || !dut.wave || dut.full) $fatal(1,"demo start");
        for(k=0;k<3600;k=k+1) begin
            frames(1);
            if(dut.status==3) saw_walk=saw_walk+1;
            if(dut.status==4) saw_medic=saw_medic+1;
            if(dut.display_stats) saw_graph=saw_graph+1;
            if(dut.heat) saw_heat=saw_heat+1;
            if(dut.status==3 && (dut.visible_ew!==9'o444 || dut.visible_ns!==9'o444)) $fatal(1,"walk unsafe");
            if(dut.status==4 && (dut.visible_ew!==9'o111 || dut.visible_ns!==9'o444)) $fatal(1,"priority unsafe");
            if(k==250) begin
                sw[4]=1;frames(4);checkpoint=dut.show_sec;frames(91);
                if(dut.status!==5 || dut.show_sec!==checkpoint) $fatal(1,"SW4 during demo");
                sw[4]=0;frames(5);
            end
        end
        $display("DEMO frames walk=%0d ambulance=%0d data=%0d heat=%0d",saw_walk,saw_medic,saw_graph,saw_heat);
        if(saw_walk!=480 || saw_medic!=720 || saw_graph!=540 || saw_heat!=420)
            $fatal(1,"demo sequence");
        sw[15]=0;frames(6);
        if(dut.demo || dut.show_sec!=0 || dut.heat || dut.wave || dut.display_stats)
            $fatal(1,"return to manual control");
        // Switch away with the setup decimal point lit, then return via SW2.
        push(4);
        sw[3]=1; frames(5); push(8);
        if(city || dut.DP!==0) $fatal(1,"setup decimal point missing");
        sw[2]=1; frames(4);
        if(!city) $fatal(1,"SW2 did not enter city from setup");
        sw[2]=0; frames(4);
        if(city || dut.DP!==0 || dut.AN!==8'hfe) $fatal(1,"SW2 setup display restore");
        $display("CITY_DIGITS_OFF_PASS");
        $display("TOP_PANEL_PASS");
        $finish;
    end
    // Sample the actual active-low pins in every city state, including demo and alarms.
    always @(negedge clk)
        if(city===1'b1 && {dut.AN,dut.SEG,dut.DP}!==16'hffff)
            $fatal(1,"city display active: AN=%h SEG=%h DP=%b",dut.AN,dut.SEG,dut.DP);

    task check_countdowns;
        integer i;
        reg [6:0] expected;
        begin
            if(dut.time_a!==20 || dut.time_b!==25) $fatal(1,"saved Plus times");
            // Step through all scan positions without waiting 32768 clocks per digit.
            for(i=0;i<8;i=i+1) begin
                @(negedge clk);
                dut.digits.scan={i[2:0],15'd1};
                #1;
                case(i)
                    7,1: expected=7'h24; // 2
                    6:   expected=7'h40; // 0
                    0:   expected=7'h12; // 5
                    default: expected=7'h7f;
                endcase
                if(dut.AN!==~(8'b1 << i) || dut.SEG!==expected || dut.DP!==1)
                    $fatal(1,"Plus digit %0d did not resume",i);
            end
        end
    endtask
    initial #5000000 $fatal(1,"panel timeout");
endmodule
