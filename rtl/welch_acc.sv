// Welch accumulator: sums the power of 16 frames per bin, then outputs (total + 8) >> 4.
//
// Input : one power value per clock with power_valid high, bins 0..128 in order, once per frame.
// Output: during the 16th frame, avg / avg_valid carry the 129 averaged bins in order.
//         (The 16th frame's running total IS the final total, so no extra read sweep is needed.)
//
// Per bin, for a power that arrives on clock t:
//   t   : read address = bin, RAM read starts
//   t+1 : RAM data (previous total) arrives; power is delayed 1 clock to meet it
//   t+2 : sum = previous total + power   (previous total taken as 0 in the first frame)
//   t+2 : sum is written back to the RAM; on frame 16 it is also rounded and sent out as avg
//
// Consecutive bins use different addresses, and the same bin comes back one frame later,
// so a write always lands long before the same address is read again (no read-after-write hazard).

module welch_acc (
    input logic clk,
    input logic rst,
    input logic [35:0] power,
    input logic power_valid,
    output logic [35:0] avg,
    output logic avg_valid
);

// ---------- bin and frame counters ----------
logic [7:0] bin;          // bin index of the power value arriving now
logic [3:0] frame_cnt;    // 0..15, wraps

always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        bin <= 0;
        frame_cnt <= 0;
    end else if (power_valid) begin
        if (bin == 128) begin
            bin <= 0;
            frame_cnt <= frame_cnt + 1;     // 15 -> 0 on its own (4 bits)
        end else begin
            bin <= bin + 1;
        end
    end
end

// ---------- totals memory: 40 bits x 256 deep, one read port and one write port ----------
logic [39:0] acc_mem [0:255];
logic [39:0] rd;                  // previous total, 1 clock after the read address
logic [7:0]  wr_addr;
logic [39:0] wr_data;
logic        wr_en;

always @(posedge clk) begin
    if (wr_en) acc_mem[wr_addr] <= wr_data;
    rd <= acc_mem[bin];
end

// ---------- stage 1 (t+1): line the power up with the RAM data ----------
logic [39:0] p_d;
logic        v1, first1, last1;
logic [7:0]  a1;

always_ff @(posedge clk or posedge rst) begin
    if (rst) v1 <= 0;
    else     v1 <= power_valid;
end

always_ff @(posedge clk) begin
    p_d    <= {4'b0, power};
    a1     <= bin;
    first1 <= (frame_cnt == 0);      // first frame: ignore whatever is stored
    last1  <= (frame_cnt == 15);     // last frame: this sum is the final total
end

// ---------- stage 2 (t+2): add; write back; send out on the last frame ----------
logic [39:0] sum;
logic        v2, last2;
logic [7:0]  a2;

always_ff @(posedge clk or posedge rst) begin
    if (rst) v2 <= 0;
    else     v2 <= v1;
end

always_ff @(posedge clk) begin
    sum   <= (first1 ? 40'd0 : rd) + p_d;
    a2    <= a1;
    last2 <= last1;
end

assign wr_en   = v2;
assign wr_addr = a2;
assign wr_data = sum;

// ---------- output (t+3): rounded average on the last frame ----------
always_ff @(posedge clk or posedge rst) begin
    if (rst) avg_valid <= 0;
    else     avg_valid <= v2 & last2;
end

always_ff @(posedge clk) begin
    avg <= (sum + 40'd8) >> 4;
end

endmodule
