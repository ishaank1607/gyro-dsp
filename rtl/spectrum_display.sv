// Spectrum display module

module spectrum_display (
    input logic clk,
    input logic rst,
    input logic [35:0] power,
    input logic power_valid,
    input logic [35:0] avg,
    input logic avg_valid,
    output logic [3:0] red,
    output logic [3:0] green,
    output logic [3:0] blue,
    output logic hsync,
    output logic vsync
);

//SIGNALS

logic [8:0] hp;             // log height of a frame bin
logic [8:0] ha;             // log height of an averaged bin
logic pv1, av1;
logic [7:0] pcnt, acnt;     // bin index being written
logic [8:0] bar_p [0:255];
logic [8:0] bar_a [0:255];
logic [8:0] rp, ra;         // heights read for the current pixel column
logic pix_en;
logic [9:0] x, y;
logic active;
logic hs, vs;
logic in_bars;
logic [9:0] xb;
logic [7:0] bin;
logic [9:0] top_p, top_a;
logic [3:0] r_n, g_n, b_n;
logic text_on, tick_on, grid_on;

//LOGIC

log_scale lp (.clk, .val(power), .height(hp));
log_scale la (.clk, .val(avg), .height(ha));

always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        pv1 <= 0;
        av1 <= 0;
        pcnt <= 0;
        acnt <= 0;
    end else begin
        pv1 <= power_valid;
        av1 <= avg_valid;
        if (pv1) pcnt <= (pcnt == 128) ? 0 : pcnt + 1;
        if (av1) acnt <= (acnt == 128) ? 0 : acnt + 1;
    end
end

always @(posedge clk) begin
    if (pv1) bar_p[pcnt] <= hp;
    if (av1) bar_a[acnt] <= ha;
    rp <= bar_p[bin];
    ra <= bar_a[bin];
end

vga_ctrl vga (.clk, .rst, .pix_en, .x, .y, .active, .hsync(hs), .vsync(vs));

axis_overlay ov (.clk, .x, .y, .text_on, .tick_on, .grid_on);

assign in_bars = (x >= 64) && (x < 580);        // 129 bins, 4 pixels each
assign xb = x - 10'd64;
assign bin = in_bars ? xb[9:2] : 8'd0;
assign top_p = 10'd420 - {1'b0, rp};
assign top_a = 10'd420 - {1'b0, ra};

always_comb begin
    r_n = 0;
    g_n = 0;
    b_n = 0;
    if (active) begin
        if (in_bars && ra != 0 && (y == top_a || y == top_a - 1)) begin
            r_n = 4'hF;
            g_n = 4'hF;
            b_n = 4'hF;     // averaged trace
        end else if (in_bars && rp != 0 && y < 420 && y >= top_p) begin
            r_n = 4'h4;
            g_n = 4'hC;
            b_n = 4'hC;     // frame bar
        end else if (text_on) begin
            r_n = 4'hD;
            g_n = 4'hD;
            b_n = 4'hD;     // labels
        end else if (tick_on || (x >= 60 && x < 584 && (y == 420 || y == 421))) begin
            r_n = 4'h8;
            g_n = 4'h8;
            b_n = 4'h8;     // ticks, axes, baseline
        end else if (grid_on) begin
            r_n = 4'h3;
            g_n = 4'h3;
            b_n = 4'h3;     // grid
        end
    end
end

always_ff @(posedge clk) begin
    if (pix_en) begin
        red <= r_n;
        green <= g_n;
        blue <= b_n;
        hsync <= hs;
        vsync <= vs;
    end
end

endmodule
