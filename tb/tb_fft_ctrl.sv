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
    logic bank_r;
    logic bank_w;
    int t_stg;
    int t_top;
    int t_bot;
    int t_k;
    int stg_v [0:1023];
    int top_v [0:1023];
    int bot_v [0:1023];
    int k_v [0:1023];
    int fd;
    int count;
    int errors;
    int ridx;
    int widx;
    // Instantiate the fft_ctrl module
    
    initial clk = 0;
    always #5 clk = ~clk;

    fft_ctrl dut (.*);



    initial begin
        fd = $fopen("C:/Users/ekwan/IshaanProjects/gyro-dsp/tb/vectors/addr.txt", "r");
        count = 0;
        errors = 0;
        if (fd == 0) begin
            $display("could not open file");
            $finish;
        end
        while ($fscanf(fd, "%d %d %d %d", t_stg, t_top, t_bot, t_k) == 4) begin
            stg_v[count] = t_stg;
            top_v[count] = t_top;
            bot_v[count] = t_bot;
            k_v[count] = t_k;
            count++;
        end
        rst = 1;
        start = 0;
        repeat (5) @(negedge clk);
        rst = 0;
        repeat (5) @(negedge clk);
        start = 1;
        @(negedge clk);
        start = 0;
        repeat (1500) @(negedge clk);
        
        $fclose(fd);
        $display("read %0d lines, ridx = %d, widx = %d, errors = %d", count, ridx, widx, errors);
        $finish;
    end

    always @(negedge clk) begin
        if (dut.cur == 2'd1) begin
            if ((r_addr_1 !== top_v[ridx]) || (r_addr_2 !== bot_v[ridx]) || (tw_addr !== k_v[ridx]) || (dut.stage !== stg_v[ridx])) begin
                $error("Error: Expected blah blah blah i'll fill something here later");
                errors++;
            end
            ridx++;
        end
        if (w_en == 1) begin
            if ( (w_addr_1 !== top_v[widx]) || (w_addr_2 !== bot_v[widx]) ) begin
                $error("Error: Expected blah blah blah i'll fill something here later");
                errors++;
            end
            widx++;
        end
    end
endmodule