// tb for mpu_reader against the behavioral MPU6500 model

module tb_mpu_reader;

    logic clk;
    logic rst;
    logic [2:0] axis;
    logic s_valid;
    logic signed [15:0] s_data;
    logic whoami_ok;
    logic err;
    logic scl_low;
    logic sda_low;
    tri1 scl;
    tri1 sda;
    int count = 0;
    int errors = 0;
    int prev = 0;

    initial clk = 0;
    always #5 clk = ~clk;

    assign scl = scl_low ? 1'b0 : 1'bz;
    assign sda = sda_low ? 1'b0 : 1'bz;

    mpu_reader #(.CLKS_PER_QTR(5), .POWERUP(200), .RESETWAIT(200)) dut (
        .clk, .rst, .axis, .s_valid, .s_data, .whoami_ok, .err,
        .scl_low, .sda_low, .sda_in(sda)
    );

    mpu_model #(.PERIOD(60000)) mpu (.sda, .scl);

    always @(negedge clk) begin
        if (s_valid) begin
            if (count > 0 && s_data !== prev + 3) begin
                errors++;
                $display("sample %0d: got %0d, expected %0d", count, s_data, prev + 3);
            end
            prev = s_data;
            count++;
        end
    end

    initial begin
        repeat (3000000) @(negedge clk);
        $display("TIMEOUT, samples = %0d", count);
        $finish;
    end

    initial begin
        rst = 1;
        axis = 2;
        repeat (5) @(negedge clk);
        rst = 0;

        wait (count == 8);
        repeat (50) @(negedge clk);

        if (!whoami_ok) begin errors++; $display("whoami_ok is low"); end
        if (err) begin errors++; $display("err is high"); end
        if (mpu.regs[8'h19] !== 8'h00) begin errors++; $display("reg 19 = %h", mpu.regs[8'h19]); end
        if (mpu.regs[8'h1A] !== 8'h01) begin errors++; $display("reg 1A = %h", mpu.regs[8'h1A]); end
        if (mpu.regs[8'h1B] !== 8'h00) begin errors++; $display("reg 1B = %h", mpu.regs[8'h1B]); end
        if (mpu.regs[8'h1C] !== 8'h00) begin errors++; $display("reg 1C = %h", mpu.regs[8'h1C]); end
        if (mpu.regs[8'h1D] !== 8'h01) begin errors++; $display("reg 1D = %h", mpu.regs[8'h1D]); end
        if (mpu.regs[8'h38] !== 8'h01) begin errors++; $display("reg 38 = %h", mpu.regs[8'h38]); end
        if (mpu.regs[8'h6B] !== 8'h01) begin errors++; $display("reg 6B = %h", mpu.regs[8'h6B]); end

        $display("MPU reader: %0d samples, whoami_ok = %0b, err = %0b, errors = %0d", count, whoami_ok, err, errors);
        $finish;
    end

endmodule
