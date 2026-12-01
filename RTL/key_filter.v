`timescale 1ns/1ns

module key_filter (
    input  wire vga_clk,
    input  wire sys_rst_n,
    input  wire key_in,
    output wire key_press,
    output wire key_hold
);

    parameter CNT_20MS_MAX = 20'd500000;  // 20 ms @ 25 MHz

    reg  key_sync1, key_sync2;
    reg [19:0] cnt_press_20ms;
    reg [19:0] cnt_release_20ms;
    reg  key_flag;
    reg  key_prev;

    // synchronize the asynchronous button into the vga_clk domain
    always @(posedge vga_clk or negedge sys_rst_n) begin
        if (!sys_rst_n) begin
            key_sync1 <= 1'b1;
            key_sync2 <= 1'b1;
        end else begin
            key_sync1 <= key_in;
            key_sync2 <= key_sync1;
        end
    end

    // counts how long the key has been pressed (0)
    always @(posedge vga_clk or negedge sys_rst_n) begin
        if (!sys_rst_n)
            cnt_press_20ms <= 20'd0;
        else if (key_sync2 == 1'b1)
            cnt_press_20ms <= 20'd0;
        else if (cnt_press_20ms >= CNT_20MS_MAX - 1'd1)
            cnt_press_20ms <= cnt_press_20ms;          // saturate
        else
            cnt_press_20ms <= cnt_press_20ms + 1'd1;
    end

    // counts how long the key has been released (1)
    always @(posedge vga_clk or negedge sys_rst_n) begin
        if (!sys_rst_n)
            cnt_release_20ms <= 20'd0;
        else if (key_sync2 == 1'b0)
            cnt_release_20ms <= 20'd0;
        else if (cnt_release_20ms >= CNT_20MS_MAX - 1'd1)
            cnt_release_20ms <= cnt_release_20ms;
        else
            cnt_release_20ms <= cnt_release_20ms + 1'd1;
    end

    // update key_flag
    always @(posedge vga_clk or negedge sys_rst_n) begin
        if (!sys_rst_n)
            key_flag <= 1'b1;
        else if (cnt_press_20ms >= CNT_20MS_MAX - 1'd1)
            key_flag <= 1'b0;
        else if (cnt_release_20ms >= CNT_20MS_MAX - 1'd1)
            key_flag <= 1'b1;
        else
            key_flag <= key_flag;
    end

    // detect the falling edge of key_flag
    always @(posedge vga_clk or negedge sys_rst_n) begin
        if (!sys_rst_n)
            key_prev <= 1'b1;
        else
            key_prev <= key_flag;
    end

    assign key_press = (key_prev == 1'b1) && (key_flag == 1'b0);
    assign key_hold  = ~key_flag;

endmodule
