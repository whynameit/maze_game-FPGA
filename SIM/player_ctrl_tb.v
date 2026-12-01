`timescale 1ns/1ns

module player_ctrl_tb;

    reg  vga_clk = 1'b0, sys_rst_n = 1'b1;
    reg  level = 1'b0, load = 1'b0, play_en = 1'b0, frame_start = 1'b0;
    reg  up_press = 0, down_press = 0, left_press = 0, right_press = 0;
    reg  up_hold  = 0, down_hold  = 0, left_hold  = 0, right_hold  = 0;
    wire [4:0] player_x;
    wire [3:0] player_y;
    wire has_key, level_done;

    integer errors   = 0;
    integer done_cnt = 0;

    always #20 vga_clk = ~vga_clk;

    player_ctrl dut (
        .vga_clk (vga_clk), .sys_rst_n (sys_rst_n),
        .level (level), .load (load), .play_en (play_en), .frame_start (frame_start),
        .up_press (up_press), .down_press (down_press),
        .left_press (left_press), .right_press (right_press),
        .up_hold (up_hold), .down_hold (down_hold),
        .left_hold (left_hold), .right_hold (right_hold),
        .player_x (player_x), .player_y (player_y),
        .has_key (has_key), .level_done (level_done)
    );

    always @(posedge vga_clk)
        if (level_done) done_cnt = done_cnt + 1;

    task wait_clk(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) @(negedge vga_clk);
        end
    endtask

    // one press pulse: "U" "D" "L" "R"
    task step(input [7:0] c);
        begin
            case (c)
                "U": up_press = 1;
                "D": down_press = 1;
                "L": left_press = 1;
                "R": right_press = 1;
            endcase
            wait_clk(1);
            up_press = 0; down_press = 0; left_press = 0; right_press = 0;
            wait_clk(2);
        end
    endtask

    // walk a whole string of moves
    task walk(input [8*128-1:0] s);
        integer i;
        begin
            for (i = 127; i >= 0; i = i - 1)
                if (s[i*8 +: 8] != 8'd0) step(s[i*8 +: 8]);
        end
    endtask

    task do_load(input lv);
        begin
            level = lv; load = 1; play_en = 1; wait_clk(1); load = 0; wait_clk(2);
        end
    endtask

    task check(input [4:0] ex, input [3:0] ey, input ek, input integer ed,
               input [8*32-1:0] msg);
        begin
            if (player_x !== ex || player_y !== ey || has_key !== ek || done_cnt !== ed) begin
                $display("FAIL: %0s  pos=(%0d,%0d) exp=(%0d,%0d) key=%b exp=%b done=%0d exp=%0d",
                         msg, player_x, player_y, ex, ey, has_key, ek, done_cnt, ed);
                errors = errors + 1;
            end else
                $display("PASS: %0s  pos=(%0d,%0d) key=%b", msg, player_x, player_y, has_key);
        end
    endtask

    // frame pulses for the hold-to-repeat test
    reg frames_on = 1'b0;
    always begin
        repeat (49) @(negedge vga_clk); 
        if (frames_on) frame_start = 1;
        @(negedge vga_clk);
        frame_start = 0;
    end

    initial begin
        $dumpfile("player_ctrl_tb.vcd");
        $dumpvars(0, player_ctrl_tb);
        #1 sys_rst_n = 1'b0; 

        wait_clk(3);
        sys_rst_n = 1;
        wait_clk(2);

        // LEVEL 1
        do_load(1'b0);
        check(1, 1, 0, 0, "L1 start (1,1)");

        step("U"); check(1, 1, 0, 0, "L1 wall above blocks");
        step("R"); check(1, 1, 0, 0, "L1 wall right blocks");

        walk("DDRRDDDDRRRRUURRDDRRUURRRRRRDDLLLLDDDDRR");
        check(15, 11, 0, 0, "L1 in front of the door");
        step("R");
        check(15, 11, 0, 0, "L1 door LOCKED without key");

        walk("LLUUUURRRRUUUUUULLLLLLDDLLLLUULLDDDD");
        check(5, 5, 1, 0, "L1 key picked up");

        walk("UUUURRDDRRRRUURRRRRRDDDDDDLLLLDDDDRRRR");
        check(17, 11, 1, 1, "L1 exit reached");

        step("L"); check(17, 11, 1, 1, "L1 locked after exit");

        // play_en = 0
        do_load(1'b1);
        play_en = 0;
        step("R"); step("R");
        check(1, 11, 0, 1, "play_en=0 freezes player");
        play_en = 1;

        // hold-to-repeat
        // L2 row 11 is "#S....#": from (1,11) right is open up to (5,11)
        frames_on = 1;
        @(negedge frame_start);
        right_press = 1; right_hold = 1; wait_clk(1); right_press = 0;
        wait_clk(50 * 19); 
        check(2, 11, 0, 1, "hold: first move only");
        wait_clk(50 * 2); 
        check(3, 11, 0, 1, "hold: 1st repeat");
        wait_clk(50 * 16); 
        check(5, 11, 0, 1, "hold: 3rd repeat");
        wait_clk(50 * 16);
        check(5, 11, 0, 1, "hold: stopped by wall");
        right_hold = 0;
        frames_on = 0;
        wait_clk(5);

        // LEVEL 2
        do_load(1'b1);
        check(1, 11, 0, 1, "L2 start (1,11)");
        walk("RRRRUURRDDRRRRRRRRUUUUUURRUU");
        step("U");
        check(17, 3, 0, 1, "L2 door LOCKED without key");
        walk("DDDDDDDDLLLLLLLLUURRUULLUUUUUULLLLLL");
        check(3, 1, 1, 1, "L2 key picked up");
        walk("RRDDLLDDRRDDDDRRDDRRRRRRRRUUUUUURRUUUU");
        check(17, 1, 1, 2, "L2 exit reached");

        if (errors == 0) $display("==== player_ctrl_tb: ALL TESTS PASSED ====");
        else  $display("==== player_ctrl_tb: %0d ERROR(S) ====", errors);
        $finish;
    end

endmodule
