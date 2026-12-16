// tb for butterfly module
 
module tb_butterfly;

logic clk;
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
logic signed [17:0] ar_v [0:4999], ai_v [0:4999], br_v [0:4999], bi_v [0:4999];
logic signed [15:0] wr_v [0:4999], wi_v [0:4999];
logic signed [17:0] exp_top_r_v [0:4999], exp_top_i_v [0:4999], exp_bot_r_v [0:4999], exp_bot_i_v [0:4999];
logic signed [17:0] t_ar, t_ai, t_br, t_bi;
logic signed [15:0] t_wr, t_wi;
int fd;
int count;
int errors;

initial clk = 0;
always #5 clk = ~clk;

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
    @(negedge clk);
    while ($fscanf(fd, "%d %d %d %d %d %d %d %d %d %d", t_ar, t_ai, t_br, t_bi, t_wr, t_wi, exp_top_r, exp_top_i, exp_bot_r, exp_bot_i) == 10) begin
        ar_v[count] = t_ar;
        ai_v[count] = t_ai;
        br_v[count] = t_br;
        bi_v[count] = t_bi;
        wr_v[count] = t_wr;
        wi_v[count] = t_wi;
        exp_top_r_v[count] = exp_top_r;
        exp_top_i_v[count] = exp_top_i;
        exp_bot_r_v[count] = exp_bot_r;
        exp_bot_i_v[count] = exp_bot_i;
        count++;
    end
    $fclose(fd);
    $display("read %0d lines", count);
    for (int k = 0; k < 5003; k++) begin
        @(negedge clk);
        if ( k>= 3) begin
            if (top_r !== exp_top_r_v[k-3] || top_i !== exp_top_i_v[k-3] || bot_r !== exp_bot_r_v[k-3] || bot_i !== exp_bot_i_v[k-3]) begin
                $display("mismatch at %0d: got (%0d, %0d), (%0d, %0d), expected (%0d, %0d), (%0d, %0d)", k-3, top_r, top_i, bot_r, bot_i, exp_top_r_v[k-3], exp_top_i_v[k-3], exp_bot_r_v[k-3], exp_bot_i_v[k-3]);
                errors++;
            end
        end
        if (k < 5000) begin
            ar = ar_v[k];
            ai = ai_v[k];
            br = br_v[k];
            bi = bi_v[k];
            wr = wr_v[k];
            wi = wi_v[k];
        end
        
    end
    $display("Total samples: 5000, Errors: %0d", errors);
    $finish;
end

endmodule