`timescale 1ns/1ns

// plays the WHOLE game with the buttons with shrunking time
// START --B2--> PLAY1 --(solve level 1)--> CLEAR --B2--> PLAY2 --(solve level 2)--> WIN --B2--> START

module maze_game_tb;

    localparam CNT = 16;
    localparam PRESS = 3 * CNT + 10; 

    reg  sys_clk = 1'b0;
    reg  sys_rst_n = 1'b1;
    reg  B2 = 1'b1, B3 = 1'b1, B4 = 1'b1, B5 = 1'b1;

    wire  hsync, vsync;
    wire [15:0] rgb;
    wire  led1, led2, led3, led4, led5;

    integer errors = 0;

    always #10 sys_clk = ~sys_clk; // 50 MHz

    maze_game #(.CNT_20MS_MAX(CNT)) dut (
        .sys_clk   (sys_clk),
        .sys_rst_n (sys_rst_n),
        .B2 (B2), .B3 (B3), .B4 (B4), .B5 (B5),
        .hsync (hsync), .vsync (vsync), .rgb (rgb),
        .led1 (led1), .led2 (led2), .led3 (led3), .led4 (led4), .led5 (led5)
    );

    // helpers
    task wait_vclk(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) @(negedge dut.vga_clk);
        end
    endtask

    // press and release one button
    task press(input [7:0] c);
        begin
            case (c)
                "U": B2 = 1'b0;
                "D": B3 = 1'b0;
                "L": B4 = 1'b0;
                "R": B5 = 1'b0;
            endcase
            wait_vclk(PRESS);
            B2 = 1'b1; B3 = 1'b1; B4 = 1'b1; B5 = 1'b1;
            wait_vclk(PRESS);
        end
    endtask

    task walk(input [8*128-1:0] s);
        integer i;
        begin
            for (i = 127; i >= 0; i = i - 1)
                if (s[i*8 +: 8] != 8'd0) press(s[i*8 +: 8]);
        end
    endtask

    task check(input [1:0] exp_page, input [4:0] ex, input [3:0] ey,
               input [8*24-1:0] msg);
        begin
            if (dut.page !== exp_page ||
                (exp_page == 2'd1 && (dut.player_x !== ex || dut.player_y !== ey))) begin
                $display("FAIL: %0s  page=%0d pos=(%0d,%0d)", msg,
                         dut.page, dut.player_x, dut.player_y);
                errors = errors + 1;
            end else
                $display("PASS: %0s  page=%0d pos=(%0d,%0d) key=%b leds=%b%b%b%b%b",
                         msg, dut.page, dut.player_x, dut.player_y, dut.has_key,
                         led1, led2, led3, led4, led5);
        end
    endtask

    // save the next complete frame as a 640x480 PPM picture
    task capture(input [8*24-1:0] fname);
        integer fd, i, n;
        begin
            fd = $fopen(fname, "w");
            $fwrite(fd, "P3\n640 480\n255\n");
            n = 0;
            @(posedge dut.vga_clk);
            while (!dut.frame_start) @(posedge dut.vga_clk);
            for (i = 0; i < 800 * 525; i = i + 1) begin
                @(negedge dut.vga_clk);
                if (dut.vga_ctrl_inst.rgb_valid) begin
                    $fwrite(fd, "%0d %0d %0d\n",
                            (rgb[15:11] * 255) / 31,
                            (rgb[10:5]  * 255) / 63,
                            (rgb[4:0]   * 255) / 31);
                    n = n + 1;
                end
            end
            $fclose(fd);
            if (n != 640 * 480) begin
                $display("FAIL: %0s has %0d pixels", fname, n);
                errors = errors + 1;
            end else
                $display("saved %0s", fname);
        end
    endtask

    // the game
    initial begin
        #1 sys_rst_n = 1'b0;
        #200 sys_rst_n = 1'b1;
        wait_vclk(PRESS);

        check(2'd0, 0, 0, "reset -> START page");
        capture("frame_1_start.ppm");

        // level 1
        press("U");   
        check(2'd1, 1, 1, "START -> LEVEL 1");
        capture("frame_2_level1.ppm");

        // start -> key
        walk("DDRRDDDDRRRRUURRDDRRUURRRRRRUUUULLLLLLDDLLLLUULLDDDD");
        check(2'd1, 5, 5, "L1 key collected");
        if (dut.has_key !== 1'b1) begin $display("FAIL: no key"); errors = errors + 1; end
        capture("frame_3_level1_key.ppm");

        // key -> exit
        walk("UUUURRDDRRRRUURRRRRRDDDDDDLLLLDDDDRRRR");
        check(2'd2, 0, 0, "L1 done -> CLEAR page");
        capture("frame_4_clear.ppm");

        // level 2
        press("R");
        check(2'd1, 1, 11, "CLEAR -> LEVEL 2");
        capture("frame_5_level2.ppm");

        walk("UURRUULLUURRUURRUULLRRDDLLDDRRDDDDRRDDRRRRRRRRUUUUUURRUUUU");
        check(2'd3, 0, 0, "L2 done -> WIN page");
        capture("frame_6_win.ppm");

        // back to the start
        press("D");
        check(2'd0, 0, 0, "WIN -> START page");

        if (errors == 0) $display("==== maze_game_tb: ALL TESTS PASSED ====");
        else  $display("==== maze_game_tb: %0d ERROR(S) ====", errors);
        $finish;
    end

endmodule
