// tb for butterfly module
 
module tb_butterfly;

logic signed [17:0] ar;
logic signed [17:0] ai;
logic signed [17:0] br;
logic signed [17:0] bi;
logic signed [15:0] wr;
logic signed [15:0] wi;
logic signed [17:0] top_r;
logic signed [17:0] top_i;
logic signed [17:0] bot_r;
logic signed [17:0] bot_i;
logic signed [17:0] exp_top_r, exp_top_i, exp_bot_r, exp_bot_i;
int fd;
int count;
int errors;

butterfly dut (.*);
initial begin
    fd = $fopen("C:/Users/ekwan/IshaanProjects/gyro-dsp/tb/vectors/butterfly.txt", "r");
    if (fd == 0) begin
        $display("could not open file");
        $finish;
    end
    ar = 0;
    ai = 0;
    br = 0;
    bi = 0;
    wr = 0;
    wi = 0;
    count = 0;
    errors = 0;
    while ($fscanf(fd, "%d %d %d %d %d %d %d %d %d %d", ar, ai, br, bi, wr, wi, exp_top_r, exp_top_i, exp_bot_r, exp_bot_i) == 10) begin
        #1;
        if (top_r !== exp_top_r) begin
            $display("sample %0d: top_r = %0d, expected = %0d", count, top_r, exp_top_r);
            errors++;
        end
        if (top_i !== exp_top_i) begin
            $display("sample %0d: top_i = %0d, expected = %0d", count, top_i, exp_top_i);
            errors++;
        end
        if (bot_r !== exp_bot_r) begin
            $display("sample %0d: bot_r = %0d, expected = %0d", count, bot_r, exp_bot_r);
            errors++;
        end
        if (bot_i !== exp_bot_i) begin
            $display("sample %0d: bot_i = %0d, expected = %0d", count, bot_i, exp_bot_i);
            errors++;
        end
        count++;
    end
    $fclose(fd);
    $display("Total samples: %0d, Errors: %0d", count, errors);
    $finish;
end

endmodule