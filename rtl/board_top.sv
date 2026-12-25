// Basys 3 top module

module board_top (
    input logic clk,
    input logic btnC,
    input logic [3:0] sw,               // sw[2:0] axis, sw[3] live sensor
    output logic [2:0] led,             // whoami ok, samples, i2c error
    inout wire i2c_scl,
    inout wire i2c_sda,
    output logic RsTx,
    output logic [3:0] vgaRed,
    output logic [3:0] vgaGreen,
    output logic [3:0] vgaBlue,
    output logic Hsync,
    output logic Vsync
);

//SIGNALS

logic [7:0] por_cnt = 8'hFF;        // power on reset
logic btn_meta, btn_sync;
logic rst;
logic s_valid;
logic signed [15:0] s_data;
logic rep_valid;
logic signed [15:0] rep_data;
logic live_valid;
logic signed [15:0] live_data;
logic [35:0] power;
logic power_valid;
logic [35:0] avg;
logic avg_valid;
logic scl_low, sda_low;
logic whoami_ok, i2c_err;
logic [6:0] blink_cnt;
logic blink;

//LOGIC

always_ff @(posedge clk) begin
    btn_meta <= btnC;
    btn_sync <= btn_meta;
    if (por_cnt != 0) por_cnt <= por_cnt - 1;
end

assign rst = btn_sync | (por_cnt != 0);

sample_replay replay (.clk, .rst, .s_valid(rep_valid), .s_data(rep_data));

mpu_reader reader (
    .clk, .rst, .axis(sw[2:0]),
    .s_valid(live_valid), .s_data(live_data),
    .whoami_ok, .err(i2c_err),
    .scl_low, .sda_low, .sda_in(i2c_sda)
);

assign i2c_scl = scl_low ? 1'b0 : 1'bz;
assign i2c_sda = sda_low ? 1'b0 : 1'bz;

assign s_valid = sw[3] ? live_valid : rep_valid;
assign s_data = sw[3] ? live_data : rep_data;

always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        blink_cnt <= 0;
        blink <= 0;
    end else if (live_valid) begin
        blink_cnt <= blink_cnt + 1;
        if (blink_cnt == 127) blink <= ~blink;
    end
end

assign led = {i2c_err, blink, whoami_ok};

gyro_top top (
    .clk, .rst, .s_valid, .s_data,
    .power, .power_valid, .avg, .avg_valid
);

packetizer pk (.clk, .rst, .avg, .avg_valid, .tx(RsTx));

spectrum_display disp (
    .clk, .rst,
    .power, .power_valid, .avg, .avg_valid,
    .red(vgaRed), .green(vgaGreen), .blue(vgaBlue),
    .hsync(Hsync), .vsync(Vsync)
);

endmodule
