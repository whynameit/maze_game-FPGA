`timescale 1ns/1ns

//TOP module
module maze_game (
    input  wire  sys_clk,  // 50 MHz
    input  wire  sys_rst_n,
    input  wire  B2, // UP
    input  wire  B3, // DOWN
    input  wire  B4, // LEFT
    input  wire  B5, // RIGHT
    output wire  hsync,
    output wire  vsync,
    output wire [15:0] rgb,
    output wire  led1,
    output wire  led2,
    output wire  led3,
    output wire  led4,
    output wire  led5
);

    parameter CNT_20MS_MAX = 20'd500000; // debounce time, 20 ms @ 25 MHz

    wire  vga_clk;
    wire [9:0]  pix_x, pix_y;
    wire [15:0] pix_data;
    wire  frame_start;

    wire up_press, down_press, left_press, right_press;
    wire up_hold,  down_hold,  left_hold,  right_hold;

    wire [1:0]  page;
    wire  level, play_en, load;
    wire [2:0]  state;
    wire [4:0]  player_x;
    wire [3:0]  player_y;
    wire  has_key, level_done;

    // clock: 50 MHz -> 25 MHz
    pll pll_inst (
        .sys_clk  (sys_clk),
        .sys_rst_n (sys_rst_n),
        .vga_clk  (vga_clk)
    );

    // buttons
    key_filter #(.CNT_20MS_MAX(CNT_20MS_MAX)) key_up_inst (
        .vga_clk (vga_clk), .sys_rst_n (sys_rst_n), .key_in (B2),
        .key_press (up_press), .key_hold (up_hold)
    );
    key_filter #(.CNT_20MS_MAX(CNT_20MS_MAX)) key_down_inst (
        .vga_clk (vga_clk), .sys_rst_n (sys_rst_n), .key_in (B3),
        .key_press (down_press), .key_hold (down_hold)
    );
    key_filter #(.CNT_20MS_MAX(CNT_20MS_MAX)) key_left_inst (
        .vga_clk (vga_clk), .sys_rst_n (sys_rst_n), .key_in (B4),
        .key_press (left_press), .key_hold (left_hold)
    );
    key_filter #(.CNT_20MS_MAX(CNT_20MS_MAX)) key_right_inst (
        .vga_clk (vga_clk), .sys_rst_n (sys_rst_n), .key_in (B5),
        .key_press (right_press), .key_hold (right_hold)
    );

    wire any_press = up_press | down_press | left_press | right_press;

    // game state machine
    game_fsm game_fsm_inst (
        .vga_clk  (vga_clk),
        .sys_rst_n  (sys_rst_n),
        .any_press  (any_press),
        .level_done (level_done),
        .page  (page),
        .level  (level),
        .play_en  (play_en),
        .load  (load),
        .state  (state)
    );

    // player
    player_ctrl player_ctrl_inst (
        .vga_clk  (vga_clk),
        .sys_rst_n  (sys_rst_n),
        .level  (level),
        .load  (load),
        .play_en  (play_en),
        .frame_start (frame_start),
        .up_press  (up_press),
        .down_press  (down_press),
        .left_press  (left_press),
        .right_press (right_press),
        .up_hold  (up_hold),
        .down_hold  (down_hold),
        .left_hold  (left_hold),
        .right_hold  (right_hold),
        .player_x  (player_x),
        .player_y  (player_y),
        .has_key  (has_key),
        .level_done  (level_done)
    );

    // picture
    vga_pic vga_pic_inst (
        .vga_clk  (vga_clk),
        .sys_rst_n  (sys_rst_n),
        .pix_x  (pix_x),
        .pix_y  (pix_y),
        .frame_start (frame_start),
        .page  (page),
        .level  (level),
        .player_x  (player_x),
        .player_y  (player_y),
        .has_key  (has_key),
        .pix_data  (pix_data)
    );

    // VGA timing
    vga_ctrl vga_ctrl_inst (
        .vga_clk  (vga_clk),
        .sys_rst_n   (sys_rst_n),
        .pix_data  (pix_data),
        .pix_x  (pix_x),
        .pix_y  (pix_y),
        .frame_start (frame_start),
        .hsync  (hsync),
        .vsync  (vsync),
        .rgb  (rgb)
    );

    // LEDs
    assign led1 = play_en & ~level;
    assign led2 = play_en & level;
    assign led3 = has_key & play_en;
    assign led4 = (page == 2'd3);
    assign led5 = up_hold | down_hold | left_hold | right_hold;

endmodule
