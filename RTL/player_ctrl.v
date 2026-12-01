`timescale 1ns/1ns

module player_ctrl (
    input  wire  vga_clk,
    input  wire  sys_rst_n,
    input  wire  level,
    input  wire  load, 
    input  wire  play_en, 
    input  wire  frame_start,
    input  wire  up_press,  down_press,  left_press,  right_press,
    input  wire  up_hold,   down_hold,   left_hold,   right_hold,
    output reg  [4:0] player_x,   // column 0 ~ 18
    output reg  [3:0] player_y,   // row 0 ~ 12
    output reg  has_key,
    output reg  level_done
);

    parameter REP_FIRST = 6'd20;
    parameter REP_NEXT  = 6'd8;

    localparam T_PATH = 3'd0;
    localparam T_WALL = 3'd1;
    localparam T_KEY  = 3'd2;
    localparam T_DOOR = 3'd3;
    localparam T_EXIT = 3'd4;

    // hold-to-repeat
    wire  any_hold = up_hold | down_hold | left_hold | right_hold;
    reg  [5:0] rep_cnt;
    wire  rep_tick = frame_start && any_hold && (rep_cnt == REP_FIRST - 1'd1);

    always @(posedge vga_clk or negedge sys_rst_n) begin
        if (!sys_rst_n)
            rep_cnt <= 6'd0;
        else if (!any_hold)
            rep_cnt <= 6'd0;
        else if (frame_start) begin
            if (rep_cnt == REP_FIRST - 1'd1)
                rep_cnt <= REP_FIRST - REP_NEXT;
            else
                rep_cnt <= rep_cnt + 1'd1;
        end
    end

    wire req_up = up_press | (rep_tick & up_hold);
    wire req_down = down_press | (rep_tick & down_hold);
    wire req_left = left_press | (rep_tick & left_hold);
    wire req_right = right_press | (rep_tick & right_hold);

    // target tile
    reg move_req;
    reg [4:0] tx;
    reg [3:0] ty;

    always @(*) begin
        move_req = 1'b1;
        tx = player_x;
        ty = player_y;
        if (req_up)
            ty = player_y - 1'd1;
        else if (req_down)
            ty = player_y + 1'd1;
        else if (req_left)
            tx = player_x - 1'd1;
        else if (req_right)
            tx = player_x + 1'd1;
        else
            move_req = 1'b0;
    end

    wire [2:0] t_tile;
    wire [4:0] start_x;
    wire [3:0] start_y;

    // map lookup at the target tile (out-of-range -> WALL)
    maze_map map_target (
        .level  (level),
        .col  (tx),
        .row  (ty),
        .tile  (t_tile),
        .start_x (start_x),
        .start_y (start_y)
    );

    wire can_move = (t_tile != T_WALL) && !((t_tile == T_DOOR) && !has_key);

    // position/key/exit
    reg done_lock;

    always @(posedge vga_clk or negedge sys_rst_n) begin
        if (!sys_rst_n) begin
            player_x  <= 5'd1;
            player_y  <= 4'd1;
            has_key  <= 1'b0;
            level_done <= 1'b0;
            done_lock  <= 1'b0;
        end else begin
            level_done <= 1'b0;
            if (load) begin
                player_x  <= start_x;
                player_y  <= start_y;
                has_key  <= 1'b0;
                done_lock <= 1'b0;
            end else if (play_en && !done_lock && move_req && can_move) begin
                player_x <= tx;
                player_y <= ty;
                if (t_tile == T_KEY)
                    has_key <= 1'b1;
                if (t_tile == T_EXIT) begin
                    level_done <= 1'b1;
                    done_lock  <= 1'b1;
                end
            end
        end
    end

endmodule
