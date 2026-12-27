`timescale 1ns/1ps

module panel_inputs #(
    parameter integer SAMPLE_DIV = 25200
) (
    input wire clk, reset_n, frame_end,
    input wire [9:0] pins,
    output wire [4:0] switches,
    output reg [4:0] taps
);
    localparam WIDTH = SAMPLE_DIV < 2 ? 1 : $clog2(SAMPLE_DIV);
    (* ASYNC_REG = "TRUE" *) reg [9:0] meta, synced;
    reg [9:0] stable, previous, older, oldest;
    reg [WIDTH-1:0] divider;
    wire [9:0] high = synced & previous & older & oldest;
    wire [9:0] low = ~(synced | previous | older | oldest);
    wire [4:0] rising = high[4:0] & ~stable[4:0];
    assign switches = stable[9:5];

    always @(posedge clk) begin
        meta <= pins;
        synced <= meta;
        if (!reset_n) begin
            stable <= 0;
            previous <= 0;
            older <= 0;
            oldest <= 0;
            divider <= 0;
            taps <= 0;
        end else begin
            if (frame_end) taps <= 0;
            if (divider == SAMPLE_DIV - 1) begin
                divider <= 0;
                previous <= synced;
                older <= previous;
                oldest <= older;
                stable <= (stable | high) & ~low;
                taps <= (frame_end ? 5'b0 : taps) | rising;
            end else divider <= divider + 1'b1;
        end
    end
endmodule
