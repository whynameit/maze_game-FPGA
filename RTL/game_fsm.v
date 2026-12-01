`timescale 1ns/1ns

// Moore state machine of the whole game

module game_fsm(
    input  wire       vga_clk,
    input  wire       sys_rst_n,
    input  wire       any_press,    
    input  wire       level_done,  
    output reg  [1:0] page, 
    output reg        level,  
    output reg        play_en,  
    output reg        load,
    output reg  [2:0] state
);

    // state encoding
    localparam S_START = 3'd0;
    localparam S_PLAY1 = 3'd1;
    localparam S_CLEAR = 3'd2;
    localparam S_PLAY2 = 3'd3;
    localparam S_WIN   = 3'd4;

    // page encoding (output)
    localparam P_START = 2'd0;
    localparam P_PLAY  = 2'd1;
    localparam P_CLEAR = 2'd2;
    localparam P_WIN   = 2'd3;

    reg [2:0] next_state;

    // seg 1: state register (sequential, non-blocking)
    always @(posedge vga_clk or negedge sys_rst_n) begin
        if (!sys_rst_n)
            state <= S_START;
        else
            state <= next_state;
    end

    // seg 2: next-state logic (combinational, blocking)
    always @(*) begin
        next_state = state;
        case (state)
            S_START: if (any_press)  next_state = S_PLAY1;
            S_PLAY1: if (level_done) next_state = S_CLEAR;
            S_CLEAR: if (any_press)  next_state = S_PLAY2;
            S_PLAY2: if (level_done) next_state = S_WIN;
            S_WIN:   if (any_press)  next_state = S_START;
            default:                 next_state = S_START;
        endcase
    end

    // seg 3: outputs (sequential, non-blocking)
    always @(posedge vga_clk or negedge sys_rst_n) begin
        if (!sys_rst_n) begin
            page    <= P_START;
            level   <= 1'b0;
            play_en <= 1'b0;
            load    <= 1'b0;
        end else begin
            // load pulse when we ENTER a play state
            load <= ((next_state == S_PLAY1) && (state != S_PLAY1))
                 || ((next_state == S_PLAY2) && (state != S_PLAY2));
            case (next_state)
                S_START: begin page <= P_START; level <= 1'b0; play_en <= 1'b0; end
                S_PLAY1: begin page <= P_PLAY;  level <= 1'b0; play_en <= 1'b1; end
                S_CLEAR: begin page <= P_CLEAR; level <= 1'b0; play_en <= 1'b0; end
                S_PLAY2: begin page <= P_PLAY;  level <= 1'b1; play_en <= 1'b1; end
                S_WIN:   begin page <= P_WIN;   level <= 1'b1; play_en <= 1'b0; end
                default: begin page <= P_START; level <= 1'b0; play_en <= 1'b0; end
            endcase
        end
    end

endmodule
