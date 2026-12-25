// UART transmitter module

module uart_tx #(
    parameter CLKS_PER_BIT = 868        // 100 MHz / 115200
)(
    input logic clk,
    input logic rst,
    input logic [7:0] data,
    input logic valid,
    output logic busy,
    output logic tx
);

//SIGNALS

logic [15:0] clk_cnt;
logic [3:0] bit_idx;
logic [9:0] shift;      // stop, data, start

//LOGIC

always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        busy <= 0;
        tx <= 1;
        clk_cnt <= 0;
        bit_idx <= 0;
        shift <= 10'h3FF;
    end else if (!busy) begin
        tx <= 1;
        if (valid) begin
            busy <= 1;
            shift <= {1'b1, data, 1'b0};
            clk_cnt <= 0;
            bit_idx <= 0;
            tx <= 0;        // start bit
        end
    end else begin
        if (clk_cnt == CLKS_PER_BIT - 1) begin
            clk_cnt <= 0;
            if (bit_idx == 9) begin
                busy <= 0;
            end else begin
                bit_idx <= bit_idx + 1;
                tx <= shift[bit_idx + 1];
            end
        end else begin
            clk_cnt <= clk_cnt + 1;
        end
    end
end

endmodule
