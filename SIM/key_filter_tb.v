`timescale 1ns/1ns

// Shrink the clock
// Checks: press with jitter; release with jitter; short glitch (< 20 clocks); long hold 

module key_filter_tb;

    localparam CNT = 20;

    reg  vga_clk   = 1'b0;
    reg  sys_rst_n = 1'b1;
    reg  key_in    = 1'b1; // active low
    wire key_press;
    wire key_hold;

    integer press_cnt = 0;
    integer errors = 0;

    always #20 vga_clk = ~vga_clk; // 25 MHz

    key_filter #(.CNT_20MS_MAX(CNT)) dut (
        .vga_clk (vga_clk),
        .sys_rst_n (sys_rst_n),
        .key_in  (key_in),
        .key_press (key_press),
        .key_hold  (key_hold)
    );

    always @(posedge vga_clk)
        if (key_press) press_cnt = press_cnt + 1;

    task wait_clk(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) @(negedge vga_clk);
        end
    endtask

    task jitter; 
        begin
            key_in = 0; wait_clk(3);
            key_in = 1; wait_clk(2);
            key_in = 0; wait_clk(5);
            key_in = 1; wait_clk(4);
            key_in = 0; wait_clk(2);
            key_in = 1; wait_clk(3);
        end
    endtask

    task check(input integer exp_cnt, input exp_hold, input [8*24-1:0] msg);
        begin
            if (press_cnt !== exp_cnt || key_hold !== exp_hold) begin
                $display("FAIL: %0s  press_cnt=%0d (exp %0d) key_hold=%b (exp %b)",
                         msg, press_cnt, exp_cnt, key_hold, exp_hold);
                errors = errors + 1;
            end else
                $display("PASS: %0s", msg);
        end
    endtask

    initial begin
        $dumpfile("key_filter_tb.vcd");
        $dumpvars(0, key_filter_tb);
        #1 sys_rst_n = 1'b0;

        wait_clk(3);
        sys_rst_n = 1'b1;
        wait_clk(30);
        check(0, 0, "idle after reset");

        // 1. press with jitter, then stable 0
        jitter;
        key_in = 0;
        wait_clk(CNT + 10);
        check(1, 1, "press with jitter");

        // 2. release with jitter, then stable 1
        jitter;
        key_in = 1;
        wait_clk(CNT + 10);
        check(1, 0, "release with jitter");

        // 3. short glitch
        key_in = 0; wait_clk(CNT / 2);
        key_in = 1; wait_clk(CNT + 10);
        check(1, 0, "short glitch ignored");

        // 4. long hold
        key_in = 0; wait_clk(10 * CNT);
        check(2, 1, "long hold = one pulse");
        key_in = 1; wait_clk(CNT + 10);
        check(2, 0, "released again");

        if (errors == 0) $display("==== key_filter_tb: ALL TESTS PASSED ====");
        else  $display("==== key_filter_tb: %0d ERROR(S) ====", errors);
        $finish;
    end

endmodule
