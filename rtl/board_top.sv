// Basys 3 top module

module board_top (
    input logic clk,
    input logic btnC,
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
logic [35:0] power;
logic power_valid;
logic [35:0] avg;
logic avg_valid;

//LOGIC

always_ff @(posedge clk) begin
    btn_meta <= btnC;
    btn_sync <= btn_meta;
    if (por_cnt != 0) por_cnt <= por_cnt - 1;
end

assign rst = btn_sync | (por_cnt != 0);

sample_replay replay (.clk, .rst, .s_valid, .s_data);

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
