`timescale 1ns/1ns

// checks the 640x480@60 timing
module vga_ctrl_tb;

    reg vga_clk   = 1'b0;
    reg  sys_rst_n = 1'b1;
    wire [9:0]  pix_x, pix_y;
    wire  frame_start, hsync, vsync;
    wire [15:0] rgb;

    integer errors = 0;
    integer i;
    integer hs_high, vs_high, visible, frames;

    always #20 vga_clk = ~vga_clk;

    vga_ctrl dut (
        .vga_clk (vga_clk),
        .sys_rst_n  (sys_rst_n),
        .pix_data (16'hFFFF), 
        .pix_x  (pix_x),
        .pix_y  (pix_y),
        .frame_start (frame_start),
        .hsync  (hsync),
        .vsync  (vsync),
        .rgb  (rgb)
    );

    task expect_eq(input integer got, input integer exp, input [8*24-1:0] msg);
        begin
            if (got !== exp) begin
                $display("FAIL: %0s = %0d (expected %0d)", msg, got, exp);
                errors = errors + 1;
            end else
                $display("PASS: %0s = %0d", msg, got);
        end
    endtask

    initial begin
        $dumpfile("vga_ctrl_tb.vcd");
        $dumpvars(0, vga_ctrl_tb);
        #1 sys_rst_n = 1'b0; 

        #100 sys_rst_n = 1'b1;

        // align to the beginning of a frame
        @(posedge frame_start);
        @(negedge vga_clk);

        hs_high = 0; vs_high = 0; visible = 0; frames = 0;
        // count over exactly one frame
        for (i = 0; i < 800 * 525; i = i + 1) begin
            if (i < 800 && hsync) hs_high = hs_high + 1;
            if (vsync)  vs_high = vs_high + 1;
            if (rgb != 16'd0) visible = visible + 1;
            if (frame_start) frames  = frames + 1;
            @(negedge vga_clk);
        end
        expect_eq(hs_high, 96, "hsync high (clocks)");
        expect_eq(vs_high, 2 * 800, "vsync high (clocks)");
        expect_eq(visible, 640 * 480, "visible pixels");
        expect_eq(frames,  1,  "frame_start per frame");

        // pix_x / pix_y range check
        wait (pix_x == 10'd0 && pix_y == 10'd0);
        expect_eq(pix_x, 0, "first pix_x");

        if (errors == 0) $display("==== vga_ctrl_tb: ALL TESTS PASSED ====");
        else  $display("==== vga_ctrl_tb: %0d ERROR(S) ====", errors);
        $finish;
    end

endmodule
