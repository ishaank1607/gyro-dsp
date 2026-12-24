// FFT core: controller + ping-pong RAM banks + twiddle ROM + butterfly
// Load (bit-reversed write into bank A) and run phase. Unload is not written yet.

module fft_core (
    input logic clk,
    input logic rst,
    input logic start,
    input logic signed [15:0] in_data,    // conditioned sample (m_data of conditioning)
    input logic in_valid,                 // m_valid of conditioning
    output logic done
);

// ---------- load: samples arrive in order 0..255, stored at the bit-reversed address ----------
logic [7:0] load_idx;     // which sample is arriving
logic [7:0] load_addr;    // bit-reversed load_idx

always_ff @(posedge clk or posedge rst) begin
    if (rst) load_idx <= 0;
    else if (in_valid) load_idx <= load_idx + 1;    // wraps 255 -> 0 for the next frame
end

// Bit reverse is just the same 8 wires in the opposite order.
assign load_addr = {load_idx[0], load_idx[1], load_idx[2], load_idx[3],
                    load_idx[4], load_idx[5], load_idx[6], load_idx[7]};

// ---------- controller ----------
logic [7:0] r_addr_1, r_addr_2, w_addr_1, w_addr_2;
logic [6:0] tw_addr;
logic w_en;
logic bank_r;   // bank being read this stage   (0 = A, 1 = B)
logic bank_w;   // read bank delayed 4 clocks; results go to the OTHER bank

fft_ctrl ctrl (
    .clk, .rst, .start, .done,
    .r_addr_1, .r_addr_2, .w_addr_1, .w_addr_2,
    .tw_addr, .w_en, .bank_w, .bank_r
);

// ---------- twiddle ROM ----------
logic signed [15:0] wr, wi;

twiddle_rom tw (.clk, .addr(tw_addr), .wr, .wi);

// ---------- butterfly ----------
logic signed [17:0] ar, ai, br, bi;
logic signed [17:0] top_r, top_i, bot_r, bot_i;

butterfly bf (
    .clk, .ar, .ai, .br, .bi, .wr, .wi,
    .top_r, .top_i, .bot_r, .bot_i
);

// ---------- RAM banks ----------
logic [7:0]  a_addr_a, a_addr_b, b_addr_a, b_addr_b;
logic        a_we, b_we;
logic [35:0] wdata_a, wdata_b;
logic [35:0] a_dout_a, a_dout_b, b_dout_a, b_dout_b;

// Bank A port a is shared: while in_valid is high it loads input samples,
// otherwise it carries the run-phase signals. Port b is run phase only.
// Load word = {sample << 2, 18'b0}: real = 16-bit sample shifted left by G = 2 (18 bits), imag = 0.
logic [7:0]  a_addr_a_m;
logic        a_we_a_m;
logic [35:0] a_din_a_m;

assign a_addr_a_m = in_valid ? load_addr : a_addr_a;
assign a_we_a_m   = in_valid ? 1'b1      : a_we;
assign a_din_a_m  = in_valid ? {in_data, 2'b00, 18'b0} : wdata_a;

tdp_ram ram_a (
    .clk,
    .we_a(a_we_a_m), .addr_a(a_addr_a_m), .din_a(a_din_a_m), .dout_a(a_dout_a),
    .we_b(a_we),     .addr_b(a_addr_b),   .din_b(wdata_b),   .dout_b(a_dout_b)
);

tdp_ram ram_b (
    .clk,
    .we_a(b_we), .addr_a(b_addr_a), .din_a(wdata_a), .dout_a(b_dout_a),
    .we_b(b_we), .addr_b(b_addr_b), .din_b(wdata_b), .dout_b(b_dout_b)
);

// Address select: a bank is read when bank_r points at it, otherwise it is
// the write bank. bank_r only flips after the last write of a stage has landed
// (the 4-clock WAIT), so it is safe to use for the address mux.
assign a_addr_a = bank_r ? w_addr_1 : r_addr_1;
assign a_addr_b = bank_r ? w_addr_2 : r_addr_2;
assign b_addr_a = bank_r ? r_addr_1 : w_addr_1;
assign b_addr_b = bank_r ? r_addr_2 : w_addr_2;

// Write enable: bank_w is the bank that was read for these results,
// so the results go into the other one.
assign a_we = w_en &  bank_w;
assign b_we = w_en & ~bank_w;

// Results are packed {real, imag}; same data goes to both banks, only one has we set.
assign wdata_a = {top_r, top_i};
assign wdata_b = {bot_r, bot_i};

// Butterfly inputs come from whichever bank is being read.
logic [35:0] rd_a, rd_b;
assign rd_a = bank_r ? b_dout_a : a_dout_a;
assign rd_b = bank_r ? b_dout_b : a_dout_b;
assign {ar, ai} = rd_a;
assign {br, bi} = rd_b;

endmodule
