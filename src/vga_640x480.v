`timescale 1ns/1ps

module vga_640x480 (
    input wire pixel_clk,
    input wire ready,
    input wire [11:0] color,
    output reg [9:0] pixel_x, pixel_y,
    output wire frame_end,
    output reg [11:0] rgb,
    output reg hsync, vsync
);
    localparam H_VISIBLE = 640, H_SYNC_START = H_VISIBLE + 16;
    localparam H_SYNC_END = H_SYNC_START + 96, H_TOTAL = H_SYNC_END + 48;
    localparam V_VISIBLE = 480, V_SYNC_START = V_VISIBLE + 10;
    localparam V_SYNC_END = V_SYNC_START + 2, V_TOTAL = V_SYNC_END + 33;

    wire line_end = (pixel_x == H_TOTAL - 1);
    wire visible = (pixel_x < H_VISIBLE && pixel_y < V_VISIBLE);
    assign frame_end = line_end && (pixel_y == V_TOTAL - 1);

    // A synchronous map/font lookup adds one cycle to the pixel path.
    reg visible_q,hs_q,vs_q;
    always @(posedge pixel_clk) begin
        if (!ready) begin
            pixel_x <= 0;
            pixel_y <= 0;
            rgb <= 0;
            visible_q<=0; hs_q<=1; vs_q<=1;
            hsync <= 1;
            vsync <= 1;
        end else begin
            pixel_x <= line_end ? 0 : pixel_x + 1'b1;
            if (line_end)
                pixel_y <= frame_end ? 0 : pixel_y + 1'b1;
            visible_q<=visible; hsync<=hs_q; vsync<=vs_q;
            rgb <= visible_q ? color : 12'h000;
            hs_q <= !(pixel_x >= H_SYNC_START && pixel_x < H_SYNC_END);
            vs_q <= !(pixel_y >= V_SYNC_START && pixel_y < V_SYNC_END);
        end
    end
endmodule
