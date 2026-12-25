// Top module

module gyro_top (
    input logic clk,
    input logic rst,
    input logic s_valid,
    input logic signed [15:0] s_data,
    output logic [35:0] power,
    output logic power_valid,
    output logic [35:0] avg,
    output logic avg_valid
);

//SIGNALS

logic m_valid;
logic signed [15:0] m_data;
logic done;

//LOGIC

conditioning cond (
    .clk, .rst, .s_valid, .s_data,
    .m_valid, .m_data
);

fft_core core (
    .clk, .rst,
    .in_data(m_data), .in_valid(m_valid),
    .done, .power, .power_valid
);

welch_acc acc (
    .clk, .rst,
    .power, .power_valid,
    .avg, .avg_valid
);

endmodule
