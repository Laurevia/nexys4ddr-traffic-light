`timescale 1ns/1ps
module audio_sim;
    reg clk=0,reset_n=0,mic=0;
    integer hits=0,sirens=0;
    wire clap,siren,mclk;
    wire [7:0] level;
    city_audio dut(.clk(clk),.reset_n(reset_n),.mic_data(mic),.mic_clk(mclk),
        .clap_event(clap),.siren_event(siren),.level(level));
    always #1 clk=~clk;
    always @(posedge clk) begin
        if(clap) hits=hits+1;
        if(siren) sirens=sirens+1;
    end
    integer sample_id=0, error=0;
    task feed;
        input integer n;
        input integer tone;
        integer j,k,target;
        begin
            for(j=0;j<n;j=j+1) begin
                case(tone)
                    0: target=0;
                    1: target=$rtoi(1500*$sin(6.283185307*sample_id/20.0));
                    2: target=$rtoi(1500*$sin(6.283185307*3*sample_id/40.0));
                    default: target=(j<60 ? (j%2==0 ? 3800 : -3800) : 0);
                endcase
                for(k=0;k<160;k=k+1) begin
                    @(negedge mclk);
                    error=error+target;
                    mic=error>=0;
                    error=mic ? error-25600 : error+25600;
                end
                sample_id=sample_id+1;
            end
        end
    endtask
    initial begin
        repeat(4) @(negedge clk); reset_n=1;
        feed(320*26,0);
        if(hits || sirens) $fatal(1,"false during silence");
        feed(320,3); feed(320*4,0);
        $display("PDM clap count=%d",hits);
        if(hits!=1 || sirens) $fatal(1,"clap detection");
        feed(320*36,0);
        feed(320*10,1);
        if(sirens!=0) $fatal(1,"single note");
        feed(320*10,2); feed(320*10,1); feed(320*2,0);
        if(sirens!=1 || hits!=1) $fatal(1,"alternating siren");
        $display("PDM_AUDIO_PASS"); $finish;
    end
endmodule

module accel_sim;
    reg clk=0,reset_n=0,sdi=0;
    wire cs,sck,mosi,quake,online;
    wire [7:0] strength;
    integer events=0,tx=0,bitcount=0;
    reg [39:0] data,response;
    reg shake=0;
    city_accel #(.START_DELAY(32),.SAMPLE_DELAY(20),.HALF_DIV(5)) dut(
        .clk(clk),.reset_n(reset_n),.acl_miso(sdi),.acl_sclk(sck),.acl_csn(cs),
        .acl_mosi(mosi),.quake_event(quake),.online(online),.vibration(strength));
    always #5 clk=~clk;
    always @(posedge clk) if(quake) events=events+1;
    always @(negedge cs) begin
        bitcount=0; data=0;
        response=tx==0 ? 40'h0000f20000 : {16'h0,(shake && tx%2==0 ? 8'he0 : 8'h00),16'h003e};
        sdi=response[39];
    end
    always @(posedge sck) begin
        data={data[38:0],mosi}; bitcount=bitcount+1;
    end
    always @(negedge sck) if(!cs && bitcount<40) sdi=response[39-bitcount];
    always @(posedge cs) if(reset_n) begin
        if(tx==0 && (bitcount!=24 || data!==24'h0b0200)) $fatal(1,"ID read");
        if(tx==1 && (bitcount!=24 || data!==24'h0a2d02)) $fatal(1,"power");
        if(tx>1 && (bitcount!=40 || data!==40'h0b08000000)) $fatal(1,"xyz burst");
        tx=tx+1;
    end
    initial begin
        repeat(3) @(negedge clk); reset_n=1;
        wait(tx==17); #1;
        if(!online || strength!=0 || events!=0) $fatal(1,"at rest");
        shake=1; wait(tx==22); #1;
        if(events!=1 || strength!=32) $fatal(1,"shake");
        $display("ADXL362_SPI_PASS"); $finish;
    end
    initial #200000 $fatal(1,"sensor timeout");
endmodule
