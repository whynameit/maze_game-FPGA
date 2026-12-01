`timescale 1ns/1ns

// Walks through every state and transition: START -> PLAY1 -> CLEAR -> PLAY2 -> WIN -> START
// and checks that wrong inputs are ignored and RESET works.
module game_fsm_tb;

    reg  vga_clk = 1'b0;
    reg  sys_rst_n = 1'b1;
    reg  any_press  = 1'b0;
    reg  level_done = 1'b0;
    wire [1:0] page;
    wire  level, play_en, load;
    wire [2:0] state;

    integer errors = 0;
    integer load_cnt = 0;

    localparam P_START = 2'd0, P_PLAY = 2'd1, P_CLEAR = 2'd2, P_WIN = 2'd3;

    always #20 vga_clk = ~vga_clk;

    game_fsm dut (
        .vga_clk (vga_clk),
        .sys_rst_n  (sys_rst_n),
        .any_press  (any_press),
        .level_done (level_done),
        .page  (page),
        .level  (level),
        .play_en (play_en),
        .load  (load),
        .state  (state)
    );

    always @(posedge vga_clk)
        if (load) load_cnt = load_cnt + 1;

    task wait_clk(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) @(negedge vga_clk);
        end
    endtask

    task pulse_press;
        begin any_press = 1; wait_clk(1); any_press = 0; wait_clk(3); end
    endtask

    task pulse_done;
        begin level_done = 1; wait_clk(1); level_done = 0; wait_clk(3); end
    endtask

    task check(input [1:0] exp_page, input exp_level, input exp_play,
               input integer exp_load, input [8*24-1:0] msg);
        begin
            if (page !== exp_page || level !== exp_level || play_en !== exp_play
                || load_cnt !== exp_load) begin
                $display("FAIL: %0s  page=%0d level=%0d play_en=%0d loads=%0d",
                         msg, page, level, play_en, load_cnt);
                errors = errors + 1;
            end else
                $display("PASS: %0s  (state=%0d)", msg, state);
        end
    endtask

    initial begin
        $dumpfile("game_fsm_tb.vcd");
        $dumpvars(0, game_fsm_tb);
        #1 sys_rst_n = 1'b0;                  // clean reset edge

        wait_clk(3);
        sys_rst_n = 1;
        wait_clk(3);
        check(P_START, 0, 0, 0, "reset -> START");

        pulse_done;
        check(P_START, 0, 0, 0, "level_done in START");

        pulse_press;
        check(P_PLAY, 0, 1, 1, "START -> PLAY1");

        pulse_press; 
        check(P_PLAY, 0, 1, 1, "press in PLAY1 ignored");

        pulse_done;
        check(P_CLEAR, 0, 0, 1, "PLAY1 -> CLEAR");

        pulse_press;
        check(P_PLAY, 1, 1, 2, "CLEAR -> PLAY2");

        pulse_done;
        check(P_WIN, 1, 0, 2, "PLAY2 -> WIN");

        pulse_press;
        check(P_START, 0, 0, 2, "WIN -> START");

        // reset in the middle of a game
        pulse_press;
        check(P_PLAY, 0, 1, 3, "START -> PLAY1 again");
        sys_rst_n = 0; wait_clk(2); sys_rst_n = 1; wait_clk(2);
        check(P_START, 0, 0, 3, "RESET -> START");

        if (errors == 0) $display("==== game_fsm_tb: ALL TESTS PASSED ====");
        else  $display("==== game_fsm_tb: %0d ERROR(S) ====", errors);
        $finish;
    end

endmodule
