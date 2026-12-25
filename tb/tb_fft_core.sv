// tb for fft_core

module tb_fft_core;

    logic clk;
    logic rst;
    logic done;
    logic [35:0] power;
    logic power_valid;
    logic [35:0] exp_pw [0:128];
    int pidx = 0;
    int perrors = 0;
    logic signed [15:0] in_data;
    logic in_valid;
    logic signed [15:0] cond_v [0:255];
    logic [17:0] exp_re [0:255];
    logic [17:0] exp_im [0:255];
    logic [17:0] got_re;
    logic [17:0] got_im;
    int errors;

    initial clk = 0;
    always #5 clk = ~clk;

    fft_core dut (.*);

    always @(negedge clk) begin
        if (power_valid) begin
            if (pidx < 129 && power !== exp_pw[pidx]) begin
                perrors++;
                if (perrors <= 10)
                    $display("power bin %0d: got %h, expected %h", pidx, power, exp_pw[pidx]);
            end
            pidx++;
        end
    end

    initial begin
        repeat (20000) @(negedge clk);
        $display("TIMEOUT: done never went high");
        $finish;
    end

    initial begin
        errors = 0;

        $readmemh("C:/Users/ekwan/IshaanProjects/gyro-dsp/tb/vectors/fft_re.mem", exp_re);
        $readmemh("C:/Users/ekwan/IshaanProjects/gyro-dsp/tb/vectors/fft_im.mem", exp_im);
        $readmemh("C:/Users/ekwan/IshaanProjects/gyro-dsp/tb/vectors/power.mem", exp_pw);
        $readmemh("C:/Users/ekwan/IshaanProjects/gyro-dsp/tb/vectors/cond.mem", cond_v);

        rst = 1;
        in_valid = 0;
        in_data = 0;
        repeat (5) @(negedge clk);
        rst = 0;
        repeat (5) @(negedge clk);

        for (int i = 0; i < 256; i++) begin
            in_data = cond_v[i];
            in_valid = 1;
            @(negedge clk);
        end
        in_valid = 0;

        wait (done == 1);
        repeat (140) @(negedge clk);

        for (int k = 0; k < 256; k++) begin
            got_re = dut.ram_a.mem[k][35:18];
            got_im = dut.ram_a.mem[k][17:0];
            if (got_re !== exp_re[k] || got_im !== exp_im[k]) begin
                errors++;
                if (errors <= 10)
                    $display("bin %0d: got re=%h im=%h, expected re=%h im=%h",
                             k, got_re, got_im, exp_re[k], exp_im[k]);
            end
        end

        $display("FFT core: 256 bins checked, errors = %0d", errors);
        $display("Power: %0d bins received (expect 129), errors = %0d", pidx, perrors);
        $finish;
    end

endmodule
