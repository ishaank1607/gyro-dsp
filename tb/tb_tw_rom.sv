//tb for twiddle_rom

module tb_tw_rom;

logic clk;
logic [6:0] addr;
logic signed [15:0] wr;
logic signed [15:0] wi;
logic signed [15:0] tb_rom_re [0:127];
logic signed [15:0] tb_rom_im [0:127];
int errors;
initial clk = 0;
always #5 clk = ~clk;

twiddle_rom dut (.*);

initial begin
    $readmemh("C:/Users/ekwan/IshaanProjects/gyro-dsp/rtl/mem/tw_re.mem", tb_rom_re);
    $readmemh("C:/Users/ekwan/IshaanProjects/gyro-dsp/rtl/mem/tw_im.mem", tb_rom_im);
    errors = 0;
    for (int i = 0; i < 129; i++) begin
        @(negedge clk);
        if (i >= 1) begin
            if (wr !== tb_rom_re[i-1]) begin
                $display("Mismatch at address %0d: Expected wr = %0d, Got wr = %0d", i-1, tb_rom_re[i-1], wr);
                errors++;
            end
            if (wi !== tb_rom_im[i-1]) begin
                $display("Mismatch at address %0d: Expected wi = %0d, Got wi = %0d", i-1, tb_rom_im[i-1], wi);
                errors++;
            end
        end
        if (i<128) addr = i;
    end
    $display("Total: 128, Errors: %0d", errors);
    $finish;
end

endmodule