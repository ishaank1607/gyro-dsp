// Twiddle ROM module

module twiddle_rom (
    input logic clk,
    input logic [6:0] addr,
    output logic signed [15:0] wr,
    output logic signed [15:0] wi
);

logic signed [15:0] rom_re [0:127];
logic signed [15:0] rom_im [0:127];

initial begin
    $readmemh("C:/Users/ekwan/IshaanProjects/gyro-dsp/rtl/mem/tw_re.mem", rom_re);
    $readmemh("C:/Users/ekwan/IshaanProjects/gyro-dsp/rtl/mem/tw_im.mem", rom_im);
end

always_ff @(posedge clk) begin
    wr <= rom_re[addr];
    wi <= rom_im[addr];
end

endmodule