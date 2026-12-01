`timescale 1ns/1ns

module maze_map(
    input  wire       level,  // 0: level 1, 1: level 2
    input  wire [4:0] col,  // 0 ~ 18
    input  wire [3:0] row,  // 0 ~ 12
    output reg  [2:0] tile,
    output reg  [4:0] start_x,  // player start tile
    output reg  [3:0] start_y
);

    localparam T_PATH = 3'd0;
    localparam T_WALL = 3'd1;
    localparam T_KEY  = 3'd2;
    localparam T_DOOR = 3'd3;
    localparam T_EXIT = 3'd4;

    reg [18:0] wall_row;
    reg [4:0]  key_x, door_x, exit_x;
    reg [3:0]  key_y, door_y, exit_y;

    // walls
    always @(*) begin
        case ({level, row})
            // LEVEL 1
            {1'b0, 4'd0 }: wall_row = 19'b1111111111111111111;  // ###################
            {1'b0, 4'd1 }: wall_row = 19'b1010000000100000001;  // #S#.......#.......#
            {1'b0, 4'd2 }: wall_row = 19'b1011101011101111101;  // #.###.#.###.#####.#
            {1'b0, 4'd3 }: wall_row = 19'b1000101000000000101;  // #...#.#.........#.#
            {1'b0, 4'd4 }: wall_row = 19'b1110101111111111101;  // ###.#.###########.#
            {1'b0, 4'd5 }: wall_row = 19'b1010101000100000001;  // #.#.#K#...#.......#
            {1'b0, 4'd6 }: wall_row = 19'b1010111010101111101;  // #.#.###.#.#.#####.#
            {1'b0, 4'd7 }: wall_row = 19'b1010000010001000001;  // #.#.....#...#.....#
            {1'b0, 4'd8 }: wall_row = 19'b1011111111111011111;  // #.###########.#####
            {1'b0, 4'd9 }: wall_row = 19'b1010000000001010001;  // #.#.........#.#...#
            {1'b0, 4'd10}: wall_row = 19'b1010101111111011101;  // #.#.#.#######.###.#
            {1'b0, 4'd11}: wall_row = 19'b1000100000000000001;  // #...#...........DE#
            {1'b0, 4'd12}: wall_row = 19'b1111111111111111111;  // ###################
            // LEVEL 2
            {1'b1, 4'd0 }: wall_row = 19'b1111111111111111111;  // ###################
            {1'b1, 4'd1 }: wall_row = 19'b1010000000000000101;  // #.#K............#E#
            {1'b1, 4'd2 }: wall_row = 19'b1011101010101110101;  // #.###.#.#.#.###.#D#
            {1'b1, 4'd3 }: wall_row = 19'b1010001000001000101;  // #.#...#.....#...#.#
            {1'b1, 4'd4 }: wall_row = 19'b1010111110111011101;  // #.#.#####.###.###.#
            {1'b1, 4'd5 }: wall_row = 19'b1000001000100010001;  // #.....#...#...#...#
            {1'b1, 4'd6 }: wall_row = 19'b1011101010101110101;  // #.###.#.#.#.###.#.#
            {1'b1, 4'd7 }: wall_row = 19'b1000101010001000101;  // #...#.#.#...#...#.#
            {1'b1, 4'd8 }: wall_row = 19'b1110101011101010101;  // ###.#.#.###.#.#.#.#
            {1'b1, 4'd9 }: wall_row = 19'b1000100010001010001;  // #...#...#...#.#...#
            {1'b1, 4'd10}: wall_row = 19'b1011101010111110101;  // #.###.#.#.#####.#.#
            {1'b1, 4'd11}: wall_row = 19'b1000001000000000001;  // #S....#...........#
            {1'b1, 4'd12}: wall_row = 19'b1111111111111111111;  // ###################
            default: wall_row = 19'b1111111111111111111;
        endcase
    end

    // start / key / door / exit
    always @(*) begin
        if (level == 1'b0) begin   // LEVEL 1
            start_x = 5'd1 ;  start_y = 4'd1;
            key_x   = 5'd5 ;  key_y   = 4'd5;
            door_x  = 5'd16;  door_y  = 4'd11;
            exit_x  = 5'd17;  exit_y  = 4'd11;
        end else begin             // LEVEL 2
            start_x = 5'd1 ;  start_y = 4'd11;
            key_x   = 5'd3 ;  key_y   = 4'd1;
            door_x  = 5'd17;  door_y  = 4'd2;
            exit_x  = 5'd17;  exit_y  = 4'd1;
        end
    end

    // tile at (col, row)
    always @(*) begin
        if (col > 5'd18 || row > 4'd12)
            tile = T_WALL;                         // outside the map
        else if (col == exit_x && row == exit_y)
            tile = T_EXIT;
        else if (col == door_x && row == door_y)
            tile = T_DOOR;
        else if (col == key_x && row == key_y)
            tile = T_KEY;
        else if (wall_row[5'd18 - col])            // bit 18 = column 0
            tile = T_WALL;
        else
            tile = T_PATH;
    end

endmodule
