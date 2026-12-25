// tb for spectrum_display, renders one VGA frame to a ppm image

module tb_display;

    logic clk;
    logic rst;
    logic [35:0] power;
    logic power_valid;
    logic [35:0] avg;
    logic avg_valid;
    logic [3:0] red;
    logic [3:0] green;
    logic [3:0] blue;
    logic hsync;
    logic vsync;
    logic [35:0] in_v [0:16*129-1];
    logic [35:0] exp_v [0:128];
    logic [11:0] img [0:479][0:639];
    int px, py;
    logic captured;
    int fd;
    int hs_edges = 0;
    int vs_edges = 0;

    initial clk = 0;
    always #5 clk = ~clk;

    spectrum_display dut (.*);

    always @(posedge clk) begin
        captured <= 0;
        if (dut.pix_en) begin
            px = dut.x;
            py = dut.y;
            captured <= 1;
        end
    end

    always @(negedge clk) begin
        if (captured && px < 640 && py < 480) img[py][px] = {red, green, blue};
    end

    always @(negedge hsync) hs_edges++;
    always @(negedge vsync) vs_edges++;

    initial begin
        $readmemh("C:/Users/ekwan/IshaanProjects/gyro-dsp/tb/vectors/welch_in.mem", in_v);
        $readmemh("C:/Users/ekwan/IshaanProjects/gyro-dsp/tb/vectors/welch_out.mem", exp_v);

        rst = 1;
        power_valid = 0;
        avg_valid = 0;
        power = 0;
        avg = 0;
        repeat (5) @(negedge clk);
        rst = 0;
        repeat (5) @(negedge clk);

        for (int k = 0; k < 129; k++) begin
            power = in_v[k];
            avg = exp_v[k];
            power_valid = 1;
            avg_valid = 1;
            @(negedge clk);
        end
        power_valid = 0;
        avg_valid = 0;

        repeat (2 * 800 * 525 * 4) @(negedge clk);

        fd = $fopen("C:/Users/ekwan/AppData/Local/Temp/claude/ff7af432d145df03/5d8b2cd2-c1a3-4e52-81fd-bea6d2ad6520/scratchpad/dbg/frame.ppm", "w");
        $fwrite(fd, "P3\n640 480\n255\n");
        for (int y = 0; y < 480; y++) begin
            for (int x = 0; x < 640; x++) begin
                $fwrite(fd, "%0d %0d %0d\n", img[y][x][11:8] * 17, img[y][x][7:4] * 17, img[y][x][3:0] * 17);
            end
        end
        $fclose(fd);

        $display("hsync falling edges %0d, vsync falling edges %0d", hs_edges, vs_edges);
        $finish;
    end

endmodule
