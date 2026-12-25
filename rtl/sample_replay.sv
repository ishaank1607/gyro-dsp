// Sample replay module, stands in for the sensor

module sample_replay #(
    parameter TICK = 100000             // 100 MHz / 1 kHz
)(
    input logic clk,
    input logic rst,
    output logic s_valid,
    output logic signed [15:0] s_data
);

//SIGNALS

logic signed [15:0] rom [0:4095];
logic signed [15:0] rom_q;
logic [16:0] tick_cnt;
logic [11:0] idx;

//LOGIC

initial begin
    $readmemh("C:/Users/ekwan/IshaanProjects/gyro-dsp/tb/vectors/input16.mem", rom);
end

always @(posedge clk) begin
    rom_q <= rom[idx];
end

assign s_data = rom_q;

always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        tick_cnt <= 0;
        idx <= 0;
        s_valid <= 0;
    end else begin
        s_valid <= 0;
        if (tick_cnt == TICK - 1) begin
            tick_cnt <= 0;
            s_valid <= 1;
            idx <= idx + 1;         // wraps after 4096 samples
        end else begin
            tick_cnt <= tick_cnt + 1;
        end
    end
end

endmodule
