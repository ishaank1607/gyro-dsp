// tb for packetizer

module tb_packetizer;

    localparam CPB = 4;
    localparam PKT = 3 + 129*5;

    logic clk;
    logic rst;
    logic [35:0] avg;
    logic avg_valid;
    logic tx;
    logic [35:0] exp_v [0:128];
    logic [7:0] rx [0:2*PKT-1];
    logic [7:0] exp_b;
    int errors = 0;

    initial clk = 0;
    always #5 clk = ~clk;

    packetizer #(.CLKS_PER_BIT(CPB)) dut (.*);

    initial begin
        for (int n = 0; n < 2*PKT; n++) begin
            @(negedge tx);
            repeat (CPB + CPB/2) @(posedge clk);
            for (int b = 0; b < 8; b++) begin
                rx[n][b] = tx;
                repeat (CPB) @(posedge clk);
            end
        end
    end

    initial begin
        repeat (200000) @(negedge clk);
        $display("TIMEOUT");
        $finish;
    end

    initial begin
        $readmemh("C:/Users/ekwan/IshaanProjects/gyro-dsp/tb/vectors/welch_out.mem", exp_v);

        rst = 1;
        avg_valid = 0;
        avg = 0;
        repeat (5) @(negedge clk);
        rst = 0;
        repeat (5) @(negedge clk);

        for (int p = 0; p < 2; p++) begin
            for (int k = 0; k < 129; k++) begin
                avg = exp_v[k];
                avg_valid = 1;
                @(negedge clk);
            end
            avg_valid = 0;
            repeat (PKT * 12 * CPB + 500) @(negedge clk);    // packet must finish before the next frame
        end

        for (int p = 0; p < 2; p++) begin
            for (int n = 0; n < PKT; n++) begin
                if (n == 0) exp_b = 8'hA5;
                else if (n == 1) exp_b = 8'h5A;
                else if (n == 2) exp_b = p;
                else begin
                    case ((n - 3) % 5)
                        0: exp_b = {4'b0, exp_v[(n-3)/5][35:32]};
                        1: exp_b = exp_v[(n-3)/5][31:24];
                        2: exp_b = exp_v[(n-3)/5][23:16];
                        3: exp_b = exp_v[(n-3)/5][15:8];
                        default: exp_b = exp_v[(n-3)/5][7:0];
                    endcase
                end
                if (rx[p*PKT + n] !== exp_b) begin
                    errors++;
                    if (errors <= 10)
                        $display("packet %0d byte %0d: got %h, expected %h", p, n, rx[p*PKT + n], exp_b);
                end
            end
        end

        $display("Packetizer: 2 packets of %0d bytes checked, errors = %0d", PKT, errors);
        $finish;
    end

endmodule
