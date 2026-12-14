//conditioning module

module conditioning (
    input clk,
    input rst,
    input s_valid,
    input signed [15:0] s_data,
    output logic m_valid,
    output logic signed [15:0] m_data
);

// SIGNALS

logic signed [15:0] mem [0:255];
logic signed [15:0] rom [0:255];
logic signed [23:0] sum;
logic signed [15:0] win;
logic signed [15:0] sample;
logic signed [15:0] mean;
logic signed [15:0] diff;
logic signed [15:0] win_d;
logic signed [31:0] prod;
logic signed [16:0] diff_inter;
logic signed [15:0] win_d1; // delayed version of win_d for multiplication
logic [7:0] idx;
logic valid_1;
logic valid_2;
logic valid_3;
logic valid_4;
typedef enum logic [1:0] {
    FILL,
    DRAIN
} state_t;
state_t cur;

//LOGIC

initial begin
    $readmemh("C:/Users/ekwan/IshaanProjects/gyro-dsp/rtl/mem/window.mem", rom);
end

always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        idx <= 0;
        sum <= 0;
        cur <= FILL;
    end else if ((cur == FILL) && (s_valid)) begin
        idx <= idx + 1;
        sum <= sum + s_data;
        if (idx == 255) begin
            cur <= DRAIN;
        end
    end
     // TODO: drain logic
    else if ((cur == DRAIN)) begin
        idx <= idx + 1;
        if (idx == 255) begin
            cur <= FILL;
        end
    end
end

always_ff @(posedge clk) begin
    if ((cur == FILL) && (s_valid)) begin
        mem[idx] <= s_data;
        if (idx == 0) begin
            sum <= s_data;
        end else begin
            sum <= sum + s_data;
        end
    end
    sample <= mem[idx];
    win <= rom[idx];
end

always_ff @(posedge clk) begin
    mean <= (128 + sum) >>> 8;
    diff_inter <= sample - mean;
    if (diff_inter > 32767) begin
        diff <= 32767;
    end else if (diff_inter < -32768) begin
        diff <= -32768;
    end else begin
        diff <= diff_inter[15:0];
    end
    prod <= (diff * win_d);
    win_d1 <= win;
    win_d <= win_d1;
    m_data <= (prod + 16384) >>> 15;
end

always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        m_valid <= 0;
        valid_1 <= 0;
        valid_2 <= 0;
        valid_3 <= 0;
        valid_4 <= 0;   
    end else begin
        valid_1 <= (cur == DRAIN);
        valid_2 <= valid_1;
        valid_3 <= valid_2;
        valid_4 <= valid_3;
        m_valid <= valid_4;
    end
end
endmodule