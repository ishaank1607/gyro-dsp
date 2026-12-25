// Packetizer module

module packetizer #(
    parameter CLKS_PER_BIT = 868
)(
    input logic clk,
    input logic rst,
    input logic [35:0] avg,
    input logic avg_valid,
    output logic tx
);

//SIGNALS

logic [35:0] frame_mem [0:128];
logic [35:0] rword;             // frame_mem[bin_i], 1 clock late
logic [7:0] wcnt;               // bins received
logic frame_full;

typedef enum logic [1:0] {
    IDLE,
    HDR,
    DATA
} state_t;
state_t cur;

logic [1:0] hdr_i;
logic [7:0] bin_i;
logic [2:0] byte_i;
logic [7:0] seq;
logic [7:0] cur_byte;
logic [7:0] tx_data;
logic tx_valid;
logic tx_busy;

//LOGIC

always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        wcnt <= 0;
        frame_full <= 0;
    end else begin
        frame_full <= 0;
        if (avg_valid) begin
            if (wcnt == 128) begin
                wcnt <= 0;
                frame_full <= 1;
            end else begin
                wcnt <= wcnt + 1;
            end
        end
    end
end

always @(posedge clk) begin
    if (avg_valid) frame_mem[wcnt] <= avg;
    rword <= frame_mem[bin_i];
end

always_comb begin
    case (byte_i)
        0: cur_byte = {4'b0, rword[35:32]};
        1: cur_byte = rword[31:24];
        2: cur_byte = rword[23:16];
        3: cur_byte = rword[15:8];
        default: cur_byte = rword[7:0];
    endcase
end

always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        cur <= IDLE;
        hdr_i <= 0;
        bin_i <= 0;
        byte_i <= 0;
        seq <= 0;
        tx_valid <= 0;
        tx_data <= 0;
    end else begin
        tx_valid <= 0;
        case (cur)
            IDLE: begin
                if (frame_full) begin
                    cur <= HDR;
                    hdr_i <= 0;
                end
            end
            HDR: begin
                if (!tx_busy && !tx_valid) begin
                    tx_valid <= 1;
                    tx_data <= (hdr_i == 0) ? 8'hA5 : (hdr_i == 1) ? 8'h5A : seq;
                    if (hdr_i == 2) begin
                        cur <= DATA;
                        bin_i <= 0;
                        byte_i <= 0;
                        seq <= seq + 1;
                    end else begin
                        hdr_i <= hdr_i + 1;
                    end
                end
            end
            DATA: begin
                if (!tx_busy && !tx_valid) begin
                    tx_valid <= 1;
                    tx_data <= cur_byte;
                    if (byte_i == 4) begin
                        byte_i <= 0;
                        if (bin_i == 128) cur <= IDLE;
                        else bin_i <= bin_i + 1;
                    end else begin
                        byte_i <= byte_i + 1;
                    end
                end
            end
        endcase
    end
end

uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) uart (
    .clk, .rst,
    .data(tx_data), .valid(tx_valid),
    .busy(tx_busy), .tx
);

endmodule
