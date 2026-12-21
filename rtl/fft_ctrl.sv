// FFT controller module

module fft_ctrl (
    input logic clk,
    input logic rst,
    input logic start,
    output logic done,
    output logic [7:0] r_addr_1,
    output logic [7:0] r_addr_2,
    output logic [7:0] w_addr_1,
    output logic [7:0] w_addr_2,
    output logic [6:0] tw_addr,
    output logic w_en,
    output logic bank
);

typedef enum logic [1:0] {
    IDLE,
    RUN,
    WAIT,
    DONE
} state_t;

state_t cur;
logic [2:0] stage;
logic [6:0] n;
logic [2:0] wait_count;
logic [7:0] half;
logic [6:0] j;

always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        cur <= IDLE;
        stage <= 0;
        n <= 0;
        wait_count <= 0;
        done <= 0;
        w_en <= 0;
        bank <= 0;
    end else begin
        case (cur)
            IDLE: begin
                done <= 0;
                w_en <= 0;
                if (start) begin
                    cur <= RUN;
                    stage <= 0;
                    n <= 0;
                    bank <= 0;
                end
            end
            RUN: begin
                n <= n + 1;
                if (n == 127) begin
                    cur <= WAIT;
                    wait_count <= 0;
                end
            end
            WAIT: begin
                if (wait_count < 3) begin
                    wait_count <= wait_count + 1;
                end else
                    if (stage == 7) begin
                        cur <= DONE;
                    end else begin
                        cur <= RUN;
                        stage <= stage + 1;
                        n <= 0;
                        bank <= ~bank; 
                    end
            end
            DONE: begin
                done <= 1;
                cur <= IDLE; // Return to IDLE after signaling done
            end
        endcase
    end
end

assign half = 8'd1 << stage;
assign j = n & (half - 1);
assign r_addr_1 = ((n >> stage) << (stage + 1)) | j;
assign r_addr_2 = r_addr_1 | half;
assign tw_addr = j << (7 - stage);

endmodule