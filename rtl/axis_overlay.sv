// Axis overlay module, labels, ticks and grid for the spectrum display

module axis_overlay (
    input logic clk,
    input logic [9:0] x,
    input logic [9:0] y,
    output logic text_on,
    output logic tick_on,
    output logic grid_on
);

//SIGNALS

localparam [3:0] CH_H = 4'd10;
localparam [3:0] CH_z = 4'd11;
localparam [3:0] CH_d = 4'd12;
localparam [3:0] CH_B = 4'd13;
localparam [3:0] CH_NONE = 4'd15;

logic t_c, k_c, g_c;

//LOGIC

// 5x7 font, one row per call, bit 4 is the left pixel
function automatic [4:0] glyph_row(input [3:0] code, input [2:0] row);
    case (code)
        0: case (row) 0: glyph_row = 5'b01110; 1: glyph_row = 5'b10001; 2: glyph_row = 5'b10011; 3: glyph_row = 5'b10101; 4: glyph_row = 5'b11001; 5: glyph_row = 5'b10001; 6: glyph_row = 5'b01110; default: glyph_row = 0; endcase
        1: case (row) 0: glyph_row = 5'b00100; 1: glyph_row = 5'b01100; 2: glyph_row = 5'b00100; 3: glyph_row = 5'b00100; 4: glyph_row = 5'b00100; 5: glyph_row = 5'b00100; 6: glyph_row = 5'b01110; default: glyph_row = 0; endcase
        2: case (row) 0: glyph_row = 5'b01110; 1: glyph_row = 5'b10001; 2: glyph_row = 5'b00001; 3: glyph_row = 5'b00010; 4: glyph_row = 5'b00100; 5: glyph_row = 5'b01000; 6: glyph_row = 5'b11111; default: glyph_row = 0; endcase
        3: case (row) 0: glyph_row = 5'b11111; 1: glyph_row = 5'b00010; 2: glyph_row = 5'b00100; 3: glyph_row = 5'b00010; 4: glyph_row = 5'b00001; 5: glyph_row = 5'b10001; 6: glyph_row = 5'b01110; default: glyph_row = 0; endcase
        4: case (row) 0: glyph_row = 5'b00010; 1: glyph_row = 5'b00110; 2: glyph_row = 5'b01010; 3: glyph_row = 5'b10010; 4: glyph_row = 5'b11111; 5: glyph_row = 5'b00010; 6: glyph_row = 5'b00010; default: glyph_row = 0; endcase
        5: case (row) 0: glyph_row = 5'b11111; 1: glyph_row = 5'b10000; 2: glyph_row = 5'b11110; 3: glyph_row = 5'b00001; 4: glyph_row = 5'b00001; 5: glyph_row = 5'b10001; 6: glyph_row = 5'b01110; default: glyph_row = 0; endcase
        6: case (row) 0: glyph_row = 5'b00110; 1: glyph_row = 5'b01000; 2: glyph_row = 5'b10000; 3: glyph_row = 5'b11110; 4: glyph_row = 5'b10001; 5: glyph_row = 5'b10001; 6: glyph_row = 5'b01110; default: glyph_row = 0; endcase
        7: case (row) 0: glyph_row = 5'b11111; 1: glyph_row = 5'b00001; 2: glyph_row = 5'b00010; 3: glyph_row = 5'b00100; 4: glyph_row = 5'b01000; 5: glyph_row = 5'b01000; 6: glyph_row = 5'b01000; default: glyph_row = 0; endcase
        8: case (row) 0: glyph_row = 5'b01110; 1: glyph_row = 5'b10001; 2: glyph_row = 5'b10001; 3: glyph_row = 5'b01110; 4: glyph_row = 5'b10001; 5: glyph_row = 5'b10001; 6: glyph_row = 5'b01110; default: glyph_row = 0; endcase
        9: case (row) 0: glyph_row = 5'b01110; 1: glyph_row = 5'b10001; 2: glyph_row = 5'b10001; 3: glyph_row = 5'b01111; 4: glyph_row = 5'b00001; 5: glyph_row = 5'b00010; 6: glyph_row = 5'b01100; default: glyph_row = 0; endcase
        CH_H: case (row) 0: glyph_row = 5'b10001; 1: glyph_row = 5'b10001; 2: glyph_row = 5'b10001; 3: glyph_row = 5'b11111; 4: glyph_row = 5'b10001; 5: glyph_row = 5'b10001; 6: glyph_row = 5'b10001; default: glyph_row = 0; endcase
        CH_z: case (row) 0: glyph_row = 5'b00000; 1: glyph_row = 5'b00000; 2: glyph_row = 5'b11111; 3: glyph_row = 5'b00010; 4: glyph_row = 5'b00100; 5: glyph_row = 5'b01000; 6: glyph_row = 5'b11111; default: glyph_row = 0; endcase
        CH_d: case (row) 0: glyph_row = 5'b00001; 1: glyph_row = 5'b00001; 2: glyph_row = 5'b01101; 3: glyph_row = 5'b10011; 4: glyph_row = 5'b10001; 5: glyph_row = 5'b10011; 6: glyph_row = 5'b01101; default: glyph_row = 0; endcase
        CH_B: case (row) 0: glyph_row = 5'b11110; 1: glyph_row = 5'b10001; 2: glyph_row = 5'b10001; 3: glyph_row = 5'b11110; 4: glyph_row = 5'b10001; 5: glyph_row = 5'b10001; 6: glyph_row = 5'b11110; default: glyph_row = 0; endcase
        default: glyph_row = 0;
    endcase
endfunction

// text of up to 3 characters, each cell 12 x 16 pixels (5x7 font at 2x with a gap)
function automatic text_px(input [9:0] px, input [9:0] py, input [9:0] lx, input [9:0] ty,
                           input [3:0] c0, input [3:0] c1, input [3:0] c2);
    logic [9:0] u, v;
    logic [3:0] ch;
    logic [3:0] ucell;
    logic [2:0] row;
    logic [2:0] col;
    logic [4:0] bits;
    text_px = 0;
    if (px >= lx && py >= ty && py < ty + 16) begin
        u = px - lx;
        v = py - ty;
        row = v[3:1];
        if (u < 12) begin
            ch = c0;
            ucell = u[3:0];
        end else if (u < 24) begin
            ch = c1;
            ucell = u - 12;
        end else if (u < 36) begin
            ch = c2;
            ucell = u - 24;
        end else begin
            ch = CH_NONE;
            ucell = 0;
        end
        col = ucell[3:1];
        if (ch != CH_NONE && col < 5 && row < 7) begin
            bits = glyph_row(ch, row);
            text_px = bits[4 - col];
        end
    end
endfunction

always_comb begin
    // frequency labels under the axis: 0 100 200 300 400 500 Hz
    t_c = text_px(x, y, 10'd58,  10'd428, 4'd0, CH_NONE, CH_NONE)
        | text_px(x, y, 10'd148, 10'd428, 4'd1, 4'd0, 4'd0)
        | text_px(x, y, 10'd251, 10'd428, 4'd2, 4'd0, 4'd0)
        | text_px(x, y, 10'd353, 10'd428, 4'd3, 4'd0, 4'd0)
        | text_px(x, y, 10'd456, 10'd428, 4'd4, 4'd0, 4'd0)
        | text_px(x, y, 10'd558, 10'd428, 4'd5, 4'd0, 4'd0)
        | text_px(x, y, 10'd308, 10'd450, CH_H, CH_z, CH_NONE);
    // power labels on the left: 0 20 40 60 80 100 dB
    t_c = t_c
        | text_px(x, y, 10'd44, 10'd412, 4'd0, CH_NONE, CH_NONE)
        | text_px(x, y, 10'd32, 10'd359, 4'd2, 4'd0, CH_NONE)
        | text_px(x, y, 10'd32, 10'd306, 4'd4, 4'd0, CH_NONE)
        | text_px(x, y, 10'd32, 10'd253, 4'd6, 4'd0, CH_NONE)
        | text_px(x, y, 10'd32, 10'd199, 4'd8, 4'd0, CH_NONE)
        | text_px(x, y, 10'd20, 10'd146, 4'd1, 4'd0, 4'd0)
        | text_px(x, y, 10'd12, 10'd120, CH_d, CH_B, CH_NONE);

    // x ticks below the baseline, y ticks left of the axis, vertical axis line
    k_c = (y >= 422 && y < 428 && (x == 64 || x == 166 || x == 269 || x == 371 || x == 474 || x == 576))
        || (x >= 56 && x < 62 && (y == 420 || y == 367 || y == 314 || y == 261 || y == 207 || y == 154))
        || ((x == 62 || x == 63) && y >= 132 && y < 422);

    // grid at each 20 dB and each 100 Hz
    g_c = (x >= 64 && x < 580 && (y == 367 || y == 314 || y == 261 || y == 207 || y == 154))
        || (y >= 134 && y < 420 && (x == 166 || x == 269 || x == 371 || x == 474 || x == 576));
end

always_ff @(posedge clk) begin
    text_on <= t_c;
    tick_on <= k_c;
    grid_on <= g_c;
end

endmodule
