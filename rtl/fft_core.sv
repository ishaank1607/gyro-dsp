// FFT core module

module fft_core (
    input logic clk,
    input logic rst,
    input logic signed [15:0] in_data,
    input logic in_valid,
    output logic done,
    output logic [35:0] power,
    output logic power_valid
);

//LOAD

logic [7:0] load_idx;       // sample number arriving
logic [7:0] load_addr;      // bit reversed load_idx
logic start;

always_ff @(posedge clk or posedge rst) begin
    if (rst) load_idx <= 0;
    else if (in_valid) load_idx <= load_idx + 1;
end

assign load_addr = {load_idx[0], load_idx[1], load_idx[2], load_idx[3],
                    load_idx[4], load_idx[5], load_idx[6], load_idx[7]};

always_ff @(posedge clk or posedge rst) begin
    if (rst) start <= 0;
    else     start <= in_valid && (load_idx == 255);    // pulse after last sample
end

//CONTROLLER

logic [7:0] r_addr_1, r_addr_2, w_addr_1, w_addr_2;
logic [6:0] tw_addr;
logic w_en;
logic bank_r;       // bank being read
logic bank_w;       // bank_r delayed 4 clocks

fft_ctrl ctrl (
    .clk, .rst, .start, .done,
    .r_addr_1, .r_addr_2, .w_addr_1, .w_addr_2,
    .tw_addr, .w_en, .bank_w, .bank_r
);

//TWIDDLE ROM

logic signed [15:0] wr, wi;

twiddle_rom tw (.clk, .addr(tw_addr), .wr, .wi);

//BUTTERFLY

logic signed [17:0] ar, ai, br, bi;
logic signed [17:0] top_r, top_i, bot_r, bot_i;

butterfly bf (
    .clk, .ar, .ai, .br, .bi, .wr, .wi,
    .top_r, .top_i, .bot_r, .bot_i
);

//UNLOAD

logic unloading;
logic [7:0] unl_idx;
logic unl_v1, unl_v2;
logic [35:0] a_dout_a, a_dout_b, b_dout_a, b_dout_b;

always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        unloading <= 0;
        unl_idx <= 0;
    end else if (done) begin
        unloading <= 1;
        unl_idx <= 0;
    end else if (unloading) begin
        if (unl_idx == 128) unloading <= 0;
        else unl_idx <= unl_idx + 1;
    end
end

always_ff @(posedge clk) begin
    unl_v1 <= unloading;
    unl_v2 <= unl_v1;
    power_valid <= unl_v2;
end

power_calc pc (
    .clk,
    .re(a_dout_b[35:18]),
    .im(a_dout_b[17:0]),
    .power
);

//RAM BANKS

logic [7:0] a_addr_a, a_addr_b, b_addr_a, b_addr_b;
logic a_we, b_we;
logic [35:0] wdata_a, wdata_b;
logic [7:0] a_addr_a_m;     // bank A port a, load or run
logic a_we_a_m;
logic [35:0] a_din_a_m;
logic [35:0] rd_a, rd_b;    // data from the bank being read

assign a_addr_a_m = in_valid ? load_addr : a_addr_a;
assign a_we_a_m = in_valid ? 1'b1 : a_we;
assign a_din_a_m = in_valid ? {in_data, 2'b00, 18'b0} : wdata_a;    // sample << 2, imag 0

tdp_ram ram_a (
    .clk,
    .we_a(a_we_a_m), .addr_a(a_addr_a_m), .din_a(a_din_a_m), .dout_a(a_dout_a),
    .we_b(a_we), .addr_b(a_addr_b), .din_b(wdata_b), .dout_b(a_dout_b)
);

tdp_ram ram_b (
    .clk,
    .we_a(b_we), .addr_a(b_addr_a), .din_a(wdata_a), .dout_a(b_dout_a),
    .we_b(b_we), .addr_b(b_addr_b), .din_b(wdata_b), .dout_b(b_dout_b)
);

assign a_addr_a = bank_r ? w_addr_1 : r_addr_1;
assign a_addr_b = unloading ? unl_idx : (bank_r ? w_addr_2 : r_addr_2);
assign b_addr_a = bank_r ? r_addr_1 : w_addr_1;
assign b_addr_b = bank_r ? r_addr_2 : w_addr_2;

assign a_we = w_en & bank_w;
assign b_we = w_en & ~bank_w;

assign wdata_a = {top_r, top_i};
assign wdata_b = {bot_r, bot_i};

assign rd_a = bank_r ? b_dout_a : a_dout_a;
assign rd_b = bank_r ? b_dout_b : a_dout_b;
assign {ar, ai} = rd_a;
assign {br, bi} = rd_b;

endmodule
