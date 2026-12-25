// tb for gyro_top

module tb_gyro_top;

    logic clk;
    logic rst;
    logic s_valid;
    logic signed [15:0] s_data;
    logic [35:0] power;
    logic power_valid;
    logic [35:0] avg;
    logic avg_valid;
    logic signed [15:0] raw_v [0:16*256-1];
    logic [35:0] exp_v [0:128];
    int aidx = 0;
    int errors = 0;

    initial clk = 0;
    always #5 clk = ~clk;

    gyro_top dut (.*);

    always @(negedge clk) begin
        if (avg_valid) begin
            if (aidx < 129 && avg !== exp_v[aidx]) begin
                errors++;
                if (errors <= 10)
                    $display("avg bin %0d: got %h, expected %h", aidx, avg, exp_v[aidx]);
            end
            aidx++;
        end
    end

    initial begin
        repeat (100000) @(negedge clk);
        $display("TIMEOUT");
        $finish;
    end

    initial begin
        $readmemh("C:/Users/ekwan/IshaanProjects/gyro-dsp/tb/vectors/input16.mem", raw_v);
        $readmemh("C:/Users/ekwan/IshaanProjects/gyro-dsp/tb/vectors/welch_out.mem", exp_v);

        rst = 1;
        s_valid = 0;
        s_data = 0;
        repeat (5) @(negedge clk);
        rst = 0;
        repeat (5) @(negedge clk);

        for (int i = 0; i < 16*256; i++) begin
            s_data = raw_v[i];
            s_valid = 1;
            @(negedge clk);
            s_valid = 0;
            repeat (9) @(negedge clk);
            if (i % 256 == 255) repeat (300) @(negedge clk);    // conditioning ignores s_valid during DRAIN
        end

        repeat (2000) @(negedge clk);
        $display("Full chain: %0d averaged bins received (expect 129), errors = %0d", aidx, errors);
        $finish;
    end

endmodule
