// Welch accumulator module

module welch_acc (
    input logic clk,
    input logic rst,
    input logic [35:0] power,
    input logic power_valid,
    output logic [35:0] avg,
    output logic avg_valid
);

//SIGNALS

logic [7:0] bin;            // bin arriving
logic [3:0] frame_cnt;      // frame number, wraps at 16
logic [39:0] acc_mem [0:255];
logic [39:0] rd;            // old total from ram
logic [7:0] wr_addr;
logic [39:0] wr_data;
logic wr_en;
logic [39:0] p_d;           // power delayed 1 clock
logic v1, first1, last1;
logic [7:0] a1;
logic [39:0] sum;           // old total + power
logic v2, last2;
logic [7:0] a2;

//LOGIC

always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        bin <= 0;
        frame_cnt <= 0;
    end else if (power_valid) begin
        if (bin == 128) begin
            bin <= 0;
            frame_cnt <= frame_cnt + 1;
        end else begin
            bin <= bin + 1;
        end
    end
end

always @(posedge clk) begin
    if (wr_en) acc_mem[wr_addr] <= wr_data;
    rd <= acc_mem[bin];
end

always_ff @(posedge clk or posedge rst) begin
    if (rst) v1 <= 0;
    else v1 <= power_valid;
end

always_ff @(posedge clk) begin
    p_d <= {4'b0, power};
    a1 <= bin;
    first1 <= (frame_cnt == 0);     // first frame ignores the old total
    last1 <= (frame_cnt == 15);     // last frame sum is the final total
end

always_ff @(posedge clk or posedge rst) begin
    if (rst) v2 <= 0;
    else v2 <= v1;
end

always_ff @(posedge clk) begin
    sum <= (first1 ? 40'd0 : rd) + p_d;
    a2 <= a1;
    last2 <= last1;
end

assign wr_en = v2;
assign wr_addr = a2;
assign wr_data = sum;

always_ff @(posedge clk or posedge rst) begin
    if (rst) avg_valid <= 0;
    else avg_valid <= v2 & last2;
end

always_ff @(posedge clk) begin
    avg <= (sum + 40'd8) >> 4;
end

endmodule
