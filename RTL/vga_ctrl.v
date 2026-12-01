`timescale 1ns/1ns

module vga_ctrl(
    input wire vga_clk,
    input wire sys_rst_n,
    input wire [15:0] pix_data,
    output wire [9:0] pix_x,
    output wire [9:0] pix_y,
    output wire frame_start,
    output wire hsync,
    output wire vsync,
    output wire [15:0] rgb
);

    localparam H_SYNC=96;
    localparam H_BACK=40;
    localparam H_LEFT=8;
    localparam H_VALID=640;
    localparam H_RIGHT=8;
    localparam H_FRONT=8;
    localparam H_TOTAL=800;
    localparam V_SYNC=2;
    localparam V_BACK=25;
    localparam V_TOP=8;
    localparam V_VALID=480;
    localparam V_BOTTOM=8;
    localparam V_FRONT=2;
    localparam V_TOTAL=525;

    localparam H_START=H_SYNC+H_BACK+H_LEFT;
    localparam V_START=V_SYNC+V_BACK+V_TOP;

    reg [9:0] cnt_h;
    reg [9:0] cnt_v;
    wire rgb_valid;
    wire pix_data_req;

    always @(posedge vga_clk or negedge sys_rst_n) begin
        if (!sys_rst_n)
            cnt_h <= 10'd0;
        else if (cnt_h == H_TOTAL-1)
            cnt_h <= 10'd0;
        else
            cnt_h <= cnt_h + 10'd1;
    end

    always @(posedge vga_clk or negedge sys_rst_n) begin
        if (!sys_rst_n)
            cnt_v <= 10'd0;
        else if (cnt_h == H_TOTAL-1) begin
            if (cnt_v == V_TOTAL-1)
                cnt_v <= 10'd0;
            else
                cnt_v <= cnt_v + 10'd1;
        end
    end

    assign frame_start = (cnt_h == 0) && (cnt_v == 0);

    assign hsync = (cnt_h < H_SYNC);
    assign vsync = (cnt_v < V_SYNC);

    assign rgb_valid = 
        (cnt_h >= H_START) 
        && (cnt_h < H_START+H_VALID)
        && (cnt_v >= V_START) 
        && (cnt_v < V_START+V_VALID);

    assign pix_data_req = 
        (cnt_h >= H_START-1) 
        && (cnt_h < H_START+H_VALID-1)
        && (cnt_v >= V_START) 
        && (cnt_v < V_START+V_VALID);
        
    assign pix_x = pix_data_req 
        ? cnt_h-(H_START-1) : 10'h3ff;
    assign pix_y = pix_data_req 
        ? cnt_v-V_START : 10'h3ff;
    assign rgb = rgb_valid ? pix_data : 16'b0;
    
endmodule