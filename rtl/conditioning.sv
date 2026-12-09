//conditioning module

module conditioning (
    input clk,
    input rst,
    input s_valid,
    input signed [15:0] s_data,
    output logic m_valid,
    output signed [15:0] m_data
);

logic signed [15:0] mem [0:255];
logic signed [23:0] sum;
logic [7:0] idx;

always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        m_valid <= 0;
        m_data <= 16'b0;
    end else if (s_valid) begin
        m_valid <= 1;
        mem[idx] <= s_data;
        idx <= idx + 1;
        sum <= sum + s_data;
    end else begin
        m_valid <= 0;
    end

end


endmodule