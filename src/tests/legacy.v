`timescale 1ns/1ps
module legacy;
    traffic_plus_sim original();
    initial begin
        wait(original.passed===1'b1);
        #10 $finish;
    end
    initial #350000 $fatal(1,"legacy sim timeout");
endmodule
