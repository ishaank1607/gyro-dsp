// tb for fft controller

module tb_fft_ctrl;

    logic clk;
    logic rst;
    logic start;
    logic done;
    logic [7:0] r_addr_1;
    logic [7:0] r_addr_2;
    logic [7:0] w_addr_1;
    logic [7:0] w_addr_2;
    logic [6:0] tw_addr;
    logic w_en;
    logic bank;

    // Instantiate the fft_ctrl module
    
    initial clk = 0;
    always #5 clk = ~clk;

    fft_ctrl dut (.*);

    initial begin
        rst = 0;
        start = 0;

        force dut.stage = 3;
        force dut.n = 21;
        #1;

        if (dut.stage !== 3 || dut.n !== 21 || dut.r_addr_1 !== 37 || dut.r_addr_2 !== 45 || dut.tw_addr !== 80) begin
            $display("Error: stage or n did not match expected values. Expected stage = 3, got %0d. Expected n = 21, got %0d. Expected r_addr_1 = 37, got %0d. Expected r_addr_2 = 45, got %0d. Expected tw_addr = 80, got %0d.", dut.stage, dut.n, dut.r_addr_1, dut.r_addr_2, dut.tw_addr);
        end else begin
            $display("FFT controller test passed.");
        end

        force dut.stage = 5;
        force dut.n = 100;
        #1;

        if (dut.stage !== 5 || dut.n !== 100 || dut.r_addr_1 !== 196 || dut.r_addr_2 !== 228 || dut.tw_addr !== 16) begin
            $display("Error: stage or n did not match expected values. Expected stage = 5, got %0d. Expected n = 100, got %0d. Expected r_addr_1 = 196, got %0d. Expected r_addr_2 = 228, got %0d. Expected tw_addr = 16, got %0d.", dut.stage, dut.n, dut.r_addr_1, dut.r_addr_2, dut.tw_addr);
        end else begin
            $display("FFT controller test passed.");
        end
        $finish;
    end
endmodule