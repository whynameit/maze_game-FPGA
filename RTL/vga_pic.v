`timescale 1ns/1ns

module vga_pic(
    input  wire vga_clk,
    input  wire  sys_rst_n,
    input  wire [9:0]  pix_x,
    input  wire [9:0]  pix_y,
    input  wire frame_start,
    input  wire [1:0]  page,
    input  wire level,
    input  wire [4:0]  player_x,
    input  wire [3:0]  player_y,
    input  wire has_key,
    output reg  [15:0] pix_data
);

    // colors
    localparam BLACK = 16'h0000;
    localparam WHITE = 16'hFFFF;
    localparam YELLOW = 16'hFFE0;
    localparam ORANGE = 16'hFD20;
    localparam CYAN = 16'h07FF;
    localparam GREEN = 16'h07E0;
    localparam GRAY = 16'h8410;
    localparam BROWN = 16'h9240;

    // page/tile codes 
    localparam P_START = 2'd0;
    localparam P_PLAY  = 2'd1;
    localparam P_CLEAR = 2'd2;
    localparam P_WIN   = 2'd3;

    localparam T_PATH = 3'd0;
    localparam T_WALL = 3'd1;
    localparam T_KEY  = 3'd2;
    localparam T_DOOR = 3'd3;
    localparam T_EXIT = 3'd4;

    // maze area
    localparam MAP_X0 = 10'd16;
    localparam MAP_Y0 = 10'd8;
    localparam MAP_W  = 10'd608;  // 19 * 32
    localparam MAP_H  = 10'd416;  // 13 * 32


    // pictures: drawn 2x bigger
    function [15:0] player_row;  // stick man
        input [3:0] r;
        begin
            case (r)
                4'd1:  player_row = 16'b0000001111000000;
                4'd2:  player_row = 16'b0000010000100000;
                4'd3:  player_row = 16'b0000010000100000;
                4'd4:  player_row = 16'b0000001111000000;
                4'd5:  player_row = 16'b0000000110000000;
                4'd6:  player_row = 16'b0001111111111000;
                4'd7:  player_row = 16'b0000000110000000;
                4'd8:  player_row = 16'b0000000110000000;
                4'd9:  player_row = 16'b0000000110000000;
                4'd10: player_row = 16'b0000001001000000;
                4'd11: player_row = 16'b0000010000100000;
                4'd12: player_row = 16'b0000100000010000;
                4'd13: player_row = 16'b0001000000001000;
                default: player_row = 16'b0;
            endcase
        end
    endfunction

    function [15:0] key_row;  // key
        input [3:0] r;
        begin
            case (r)
                4'd5:  key_row = 16'b0011100000000000;
                4'd6:  key_row = 16'b0100010000000000;
                4'd7:  key_row = 16'b0100011111111110; 
                4'd8:  key_row = 16'b0100010000100100;
                4'd9:  key_row = 16'b0011100000100100;
                default: key_row = 16'b0;
            endcase
        end
    endfunction

    // color of one map tile at (lx, ly)
    function [15:0] tile_color;
        input [2:0] t;
        input [4:0] lx;
        input [4:0] ly;
        input hk;
        reg [15:0] krow;
        begin
            krow = key_row(ly[4:1]);
            case (t)
                T_WALL: tile_color = GRAY;
                T_KEY:  tile_color = (!hk && krow[4'd15 - lx[4:1]]) ? ORANGE : BLACK;
                T_DOOR: tile_color = hk ? BLACK : BROWN;  // opened door = path
                T_EXIT: tile_color = GREEN;
                default: tile_color = BLACK;  // path
            endcase
        end
    endfunction


    // blinking (for "PRESS ANY KEY")
    reg [5:0] frame_cnt;
    always @(posedge vga_clk or negedge sys_rst_n) begin
        if (!sys_rst_n)
            frame_cnt <= 6'd0;
        else if (frame_start)
            frame_cnt <= frame_cnt + 1'd1;
    end
    wire blink_on = ~frame_cnt[5];


    // PLAY page
    wire in_map = (pix_x >= MAP_X0) && (pix_x < MAP_X0 + MAP_W)
                     && (pix_y >= MAP_Y0) && (pix_y < MAP_Y0 + MAP_H);
    wire [9:0] map_x  = pix_x - MAP_X0;
    wire [9:0] map_y  = pix_y - MAP_Y0;
    wire [4:0] col = map_x[9:5];
    wire [3:0] row  = map_y[8:5];
    wire [4:0] lx = map_x[4:0];
    wire [4:0] ly = map_y[4:0];

    wire [2:0] tile;
    wire [4:0] unused_sx;
    wire [3:0] unused_sy;

    maze_map map_draw (
        .level   (level),
        .col     (col),
        .row     (row),
        .tile    (tile),
        .start_x (unused_sx),
        .start_y (unused_sy)
    );

    wire [15:0] p_row  = player_row(ly[4:1]);
    wire  on_player = (col == player_x) && (row == player_y) && p_row[4'd15 - lx[4:1]];


    // player picture on START and WIN pages
    localparam BIG_X = 10'd288;
    wire [9:0]  big_y  = (page == P_WIN) ? 10'd268 : 10'd124;
    wire  in_big  = (pix_x >= BIG_X) && (pix_x < BIG_X + 10'd64)
                       && (pix_y >= big_y) && (pix_y < big_y + 10'd64);
    wire [9:0]  big_dx  = pix_x - BIG_X;
    wire [9:0]  big_dy  = pix_y - big_y;
    wire [15:0] big_row = player_row(big_dy[5:2]);
    wire  on_big  = in_big && big_row[4'd15 - big_dx[5:2]];


    // START page legend: KEY DOOR EXIT
    localparam LEG_Y = 10'd340;
    wire in_leg_y = (pix_y >= LEG_Y) && (pix_y < LEG_Y + 10'd32);
    wire [9:0]  leg_dy   = pix_y - LEG_Y;
    wire in_icon_key  = in_leg_y && (pix_x >= 10'd136) && (pix_x < 10'd168);
    wire in_icon_door = in_leg_y && (pix_x >= 10'd264) && (pix_x < 10'd296);
    wire in_icon_exit = in_leg_y && (pix_x >= 10'd408) && (pix_x < 10'd440);
    wire [9:0]  icon_dx_key  = pix_x - 10'd136;
    wire [9:0]  icon_dx_door = pix_x - 10'd264;
    wire [9:0]  icon_dx_exit = pix_x - 10'd408;


    // text:
    // START
    wire on_title, on_rule1, on_rule2, on_ctrl, on_press, on_lg_key, on_lg_door, on_lg_exit;
    text_box #(.X0(192), .Y0(48),  .LEN(4),  .SHIFT(3)) t_title (pix_x, pix_y, "MAZE", on_title);
    text_box #(.X0(104), .Y0(212), .LEN(27), .SHIFT(1)) t_rule1 (pix_x, pix_y, "GET THE KEY - OPEN THE DOOR", on_rule1);
    text_box #(.X0(168), .Y0(240), .LEN(19), .SHIFT(1)) t_rule2 (pix_x, pix_y, "THEN REACH THE EXIT", on_rule2);
    text_box #(.X0(56),  .Y0(292), .LEN(33), .SHIFT(1)) t_ctrl  (pix_x, pix_y, "B2:UP  B3:DOWN  B4:LEFT  B5:RIGHT", on_ctrl);
    text_box #(.X0(176), .Y0(348), .LEN(3),  .SHIFT(1)) t_lgk   (pix_x, pix_y, "KEY",  on_lg_key);
    text_box #(.X0(304), .Y0(348), .LEN(4),  .SHIFT(1)) t_lgd   (pix_x, pix_y, "DOOR", on_lg_door);
    text_box #(.X0(448), .Y0(348), .LEN(4),  .SHIFT(1)) t_lge   (pix_x, pix_y, "EXIT", on_lg_exit);
    text_box #(.X0(216), .Y0(408), .LEN(13), .SHIFT(1)) t_press (pix_x, pix_y, "PRESS ANY KEY", on_press);

    // CLEAR
    wire on_clear, on_next;
    text_box #(.X0(96),  .Y0(150), .LEN(14), .SHIFT(2)) t_clear (pix_x, pix_y, "LEVEL 1 CLEAR!", on_clear);
    text_box #(.X0(216), .Y0(230), .LEN(13), .SHIFT(1)) t_next  (pix_x, pix_y, "NEXT: LEVEL 2", on_next);

    // WIN
    wire on_win, on_all, on_again, on_reset;
    text_box #(.X0(96),  .Y0(90),  .LEN(7),  .SHIFT(3)) t_win   (pix_x, pix_y, "YOU WIN", on_win);
    text_box #(.X0(168), .Y0(200), .LEN(19), .SHIFT(1)) t_all   (pix_x, pix_y, "ALL LEVELS CLEARED!", on_all);
    text_box #(.X0(104), .Y0(372), .LEN(27), .SHIFT(1)) t_again (pix_x, pix_y, "PRESS ANY KEY TO PLAY AGAIN", on_again);
    text_box #(.X0(208), .Y0(404), .LEN(14), .SHIFT(1)) t_reset (pix_x, pix_y, "OR PRESS RESET", on_reset);

    // PLAY status bar
    wire on_hud_lv, on_hud_hint, on_hud_key;
    wire [8*7-1:0]  hud_lv   = {"LEVEL ", (level ? "2" : "1")};
    wire [8*15-1:0] hud_hint = has_key ? "GO TO THE EXIT!" : "FIND THE KEY!  ";
    wire [8*7-1:0]  hud_key  = has_key ? "KEY:YES" : "KEY:NO ";
    text_box #(.X0(16),  .Y0(440), .LEN(7),  .SHIFT(1)) t_hud_lv   (pix_x, pix_y, hud_lv,   on_hud_lv);
    text_box #(.X0(200), .Y0(440), .LEN(15), .SHIFT(1)) t_hud_hint (pix_x, pix_y, hud_hint, on_hud_hint);
    text_box #(.X0(512), .Y0(440), .LEN(7),  .SHIFT(1)) t_hud_key  (pix_x, pix_y, hud_key,  on_hud_key);

    // gray frame around the START / CLEAR / WIN pages
    wire on_frame = (pix_x < 10'd16) || (pix_x >= 10'd624) || (pix_y < 10'd16) || (pix_y >= 10'd464);


    // color selection
    reg [15:0] color;
    always @(*) begin
        color = BLACK;
        case (page)
            P_START: begin
                if (on_frame)  color = GRAY;
                else if (on_title)  color = WHITE;
                else if (on_big)  color = YELLOW;
                else if (on_rule1)  color = YELLOW;
                else if (on_rule2)  color = GREEN;
                else if (on_ctrl)  color = WHITE;
                else if (in_icon_key)  color = tile_color(T_KEY,  icon_dx_key[4:0],  leg_dy[4:0], 1'b0);
                else if (in_icon_door)  color = tile_color(T_DOOR, icon_dx_door[4:0], leg_dy[4:0], 1'b0);
                else if (in_icon_exit)  color = tile_color(T_EXIT, icon_dx_exit[4:0], leg_dy[4:0], 1'b0);
                else if (on_lg_key | on_lg_door | on_lg_exit) color = WHITE;
                else if (on_press && blink_on)  color = CYAN;
            end
            P_PLAY: begin
                if (in_map) begin
                    if (on_player)  color = YELLOW;
                    else  color = tile_color(tile, lx, ly, has_key);
                end
                else if (pix_y == 10'd428 || pix_y == 10'd429) color = GRAY;
                else if (on_hud_lv)  color = WHITE;
                else if (on_hud_hint)  color = has_key ? GREEN : YELLOW;
                else if (on_hud_key)  color = has_key ? ORANGE : WHITE;
            end
            P_CLEAR: begin
                if (on_frame)  color = GRAY;
                else if (on_clear)  color = GREEN;
                else if (on_next)   color = YELLOW;
                else if (on_press && blink_on)  color = CYAN;
            end
            P_WIN: begin
                if (on_frame)  color = GRAY;
                else if (on_win)   color = GREEN;
                else if (on_all)  color = YELLOW;
                else if (on_big)  color = YELLOW;
                else if (on_again && blink_on)  color = CYAN;
                else if (on_reset)  color = WHITE;
            end
            default: color = BLACK;
        endcase
    end

    always @(posedge vga_clk or negedge sys_rst_n) begin
        if (!sys_rst_n)
            pix_data <= BLACK;
        else
            pix_data <= color;
    end

endmodule
