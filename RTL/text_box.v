`timescale 1ns/1ns

// draws one line of text
module text_box (
    input  wire [9:0]  pix_x,
    input  wire [9:0]  pix_y,
    input  wire [8*LEN-1:0] str,
    output wire on
);

    parameter X0 = 0;
    parameter Y0 = 0;
    parameter LEN = 1;
    parameter SHIFT = 1;

    localparam W = (LEN * 8) << SHIFT; 
    localparam H = 8 << SHIFT; 

    wire in_box = (pix_x >= X0) && (pix_x < X0 + W) && (pix_y >= Y0) && (pix_y < Y0 + H);

    wire [9:0]  dx = pix_x - X0;
    wire [9:0]  dy = pix_y - Y0;
    wire [9:0]  idx = in_box ? (dx >> (3 + SHIFT)) : 10'd0; // which character
    wire [2:0]  lx = dx >> SHIFT; 
    wire [2:0]  ly = dy >> SHIFT; 
    wire [7:0]  ch  = str[(LEN - 1 - idx) * 8 +: 8];
    wire [7:0]  bits;

    font_rom font (
        .ch (ch),
        .row (ly),
        .bits (bits)
    );

    assign on = in_box && bits[3'd7 - lx];

endmodule
