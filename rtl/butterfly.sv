// FFT butterfly module

module butterfly (
    input logic clk,
    input signed [17:0] ar,
    input signed [17:0] ai,
    input signed [17:0] br,
    input signed [17:0] bi,
    input signed [15:0] wr,
    input signed [15:0] wi,
    output logic signed [17:0] top_r,
    output logic signed [17:0] top_i,
    output logic signed [17:0] bot_r,
    output logic signed [17:0] bot_i
);

//SIGNALS

//logic signed [33:0] prod_r;         // br*wr
//logic signed [33:0] prod_i;         // bi*wi
//logic signed [33:0] mixed1;         // br*wi
//logic signed [33:0] mixed2;         // bi*wr
logic signed [34:0] sum_inter;      // mixed1 + mixed2
logic signed [34:0] diff_inter;     // prod_r - prod_i
logic signed [19:0] tr;             // top_r after rounding
logic signed [19:0] ti;             // top_i after rounding
logic signed [20:0] sum_r;          // ar + tr
logic signed [20:0] sum_i;          // ai + ti
logic signed [20:0] diff_r;         // ar - tr
logic signed [20:0] diff_i;         // ai - ti
logic signed [19:0] half_sum_r;     // half of sum_r
logic signed [19:0] half_sum_i;     // half of sum_i
logic signed [19:0] half_diff_r;    // half of diff_r
logic signed [19:0] half_diff_i;    // half of diff_i
logic signed [17:0] ar_d;
logic signed [17:0] ai_d;
//LOGIC

always_ff @(posedge clk) begin
    sum_inter <= br*wi + bi*wr;
    diff_inter <= br*wr - bi*wi;
    ar_d <= ar;
    ai_d <= ai;
end

assign ti = (sum_inter + 16384) >>> 15;
assign tr = (diff_inter + 16384) >>> 15;

always_ff @(posedge clk) begin
    sum_r <= ar_d + tr;
    sum_i <= ai_d + ti;
    diff_r <= ar_d - tr;
    diff_i <= ai_d - ti;
end

assign half_sum_r = (sum_r + 1) >>> 1;
assign half_sum_i = (sum_i + 1) >>> 1;
assign half_diff_r = (diff_r + 1) >>> 1;
assign half_diff_i = (diff_i + 1) >>> 1;

always_ff @(posedge clk) begin
    top_r <= (half_sum_r > 131071) ? 131071
             : (half_sum_r < -131072) ? -131072
             : half_sum_r[17:0];
    top_i <= (half_sum_i > 131071) ? 131071
             : (half_sum_i < -131072) ? -131072
             : half_sum_i[17:0];
    bot_r <= (half_diff_r > 131071) ? 131071
             : (half_diff_r < -131072) ? -131072
             : half_diff_r[17:0];
    bot_i <= (half_diff_i > 131071) ? 131071
             : (half_diff_i < -131072) ? -131072
             : half_diff_i[17:0];
end

endmodule