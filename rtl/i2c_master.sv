// I2C master module, byte engine

module i2c_master #(
    parameter CLKS_PER_QTR = 62         // 4 quarters per bit, about 400 kHz at 100 MHz
)(
    input logic clk,
    input logic rst,
    input logic cmd_valid,
    input logic [1:0] cmd,              // 0 start, 1 stop, 2 write, 3 read
    input logic [7:0] wdata,
    input logic nack,                   // read: send nack after this byte
    output logic busy,
    output logic done,
    output logic [7:0] rdata,
    output logic ack,                   // write: slave acked
    output logic scl_low,               // open drain, 1 pulls the line low
    output logic sda_low,
    input logic sda_in
);

//SIGNALS

localparam START = 2'd0;
localparam STOP = 2'd1;
localparam WRITE = 2'd2;
localparam READ = 2'd3;

typedef enum logic [2:0] {
    IDLE,
    S_START,
    S_STOP,
    S_WR,
    S_RD
} state_t;
state_t cur;

logic [15:0] tcnt;
logic [1:0] q;                          // quarter of the bit
logic [3:0] bitn;                       // 0..7 data, 8 ack
logic [7:0] shift;
logic nack_r;
logic sda_m, sda_s;                     // synchronizer
logic tick;

//LOGIC

assign tick = (tcnt == CLKS_PER_QTR - 1);
assign busy = (cur != IDLE);

always_ff @(posedge clk) begin
    sda_m <= sda_in;
    sda_s <= sda_m;
end

always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        cur <= IDLE;
        tcnt <= 0;
        q <= 0;
        bitn <= 0;
        shift <= 0;
        nack_r <= 0;
        scl_low <= 0;
        sda_low <= 0;
        done <= 0;
        rdata <= 0;
        ack <= 0;
    end else begin
        done <= 0;
        case (cur)
            IDLE: begin
                if (cmd_valid) begin
                    tcnt <= 0;
                    q <= 0;
                    bitn <= 0;
                    nack_r <= nack;
                    case (cmd)
                        START: begin
                            cur <= S_START;
                            sda_low <= 0;
                        end
                        STOP: begin
                            cur <= S_STOP;
                            sda_low <= 1;
                        end
                        WRITE: begin
                            cur <= S_WR;
                            shift <= wdata;
                            sda_low <= ~wdata[7];
                        end
                        READ: begin
                            cur <= S_RD;
                            shift <= 0;
                            sda_low <= 0;
                        end
                    endcase
                end
            end
            default: begin
                if (tick) begin
                    tcnt <= 0;
                    q <= q + 1;
                    case (cur)
                        S_START: begin
                            case (q)
                                0: scl_low <= 0;
                                1: sda_low <= 1;
                                2: scl_low <= 1;
                                3: begin
                                    cur <= IDLE;
                                    done <= 1;
                                end
                            endcase
                        end
                        S_STOP: begin
                            case (q)
                                0: scl_low <= 0;
                                1: sda_low <= 0;
                                3: begin
                                    cur <= IDLE;
                                    done <= 1;
                                end
                            endcase
                        end
                        S_WR: begin
                            case (q)
                                0: scl_low <= 0;
                                2: begin
                                    scl_low <= 1;
                                    if (bitn == 8) ack <= ~sda_s;
                                end
                                3: begin
                                    if (bitn == 8) begin
                                        cur <= IDLE;
                                        done <= 1;
                                    end else begin
                                        bitn <= bitn + 1;
                                        shift <= {shift[6:0], 1'b0};
                                        sda_low <= (bitn == 7) ? 1'b0 : ~shift[6];
                                    end
                                end
                            endcase
                        end
                        S_RD: begin
                            case (q)
                                0: scl_low <= 0;
                                2: begin
                                    scl_low <= 1;
                                    if (bitn < 8) shift <= {shift[6:0], sda_s};
                                end
                                3: begin
                                    if (bitn == 8) begin
                                        cur <= IDLE;
                                        done <= 1;
                                        rdata <= shift;
                                    end else begin
                                        bitn <= bitn + 1;
                                        sda_low <= (bitn == 7) ? ~nack_r : 1'b0;
                                    end
                                end
                            endcase
                        end
                    endcase
                end else begin
                    tcnt <= tcnt + 1;
                end
            end
        endcase
    end
end

endmodule
