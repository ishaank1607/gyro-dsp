// tb for welch_acc: two rounds of 16 frames (the second round checks that frame 0 ignores old totals)

module tb_welch_acc;

    logic clk;
    logic rst;
    logic [35:0] power;
    logic power_valid;
    logic [35:0] avg;
    logic avg_valid;

    logic [35:0] in_v  [0:16*129-1];
    logic [35:0] exp_v [0:128];

    int aidx = 0;       // averaged bins received so far
    int errors = 0;

    initial clk = 0;
    always #5 clk = ~clk;

    welch_acc dut (.*);

    // Checker: every avg_valid clock is the next averaged bin; two rounds give 258 in total
    always @(negedge clk) begin
        if (avg_valid) begin
            if (avg !== exp_v[aidx % 129]) begin
                errors++;
                if (errors <= 10)
                    $display("avg #%0d (bin %0d): got %h, expected %h",
                             aidx, aidx % 129, avg, exp_v[aidx % 129]);
            end
            aidx++;
        end
    end

    // Timeout
    initial begin
        repeat (20000) @(negedge clk);
        $display("TIMEOUT");
        $finish;
    end

    initial begin
        $readmemh("C:/Users/ekwan/IshaanProjects/gyro-dsp/tb/vectors/welch_in.mem", in_v);
        $readmemh("C:/Users/ekwan/IshaanProjects/gyro-dsp/tb/vectors/welch_out.mem", exp_v);

        rst = 1;
        power_valid = 0;
        power = 0;
        repeat (5) @(negedge clk);
        rst = 0;
        repeat (5) @(negedge clk);

        for (int round = 0; round < 2; round++) begin
            for (int f = 0; f < 16; f++) begin
                for (int k = 0; k < 129; k++) begin
                    power = in_v[f*129 + k];
                    power_valid = 1;
                    @(negedge clk);
                end
                power_valid = 0;
                repeat (20) @(negedge clk);    // idle gap between frames
            end
        end

        repeat (10) @(negedge clk);
        $display("Welch: %0d averaged bins received (expect 258), errors = %0d", aidx, errors);
        $finish;
    end

endmodule
