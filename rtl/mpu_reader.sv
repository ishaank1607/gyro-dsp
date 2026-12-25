// MPU6500 reader module

module mpu_reader #(
    parameter CLKS_PER_QTR = 62,
    parameter POWERUP = 10_000_000,         // 100 ms
    parameter RESETWAIT = 10_000_000        // 100 ms
)(
    input logic clk,
    input logic rst,
    input logic [2:0] axis,                 // 0-2 accel x y z, 3-5 gyro x y z
    output logic s_valid,
    output logic signed [15:0] s_data,
    output logic whoami_ok,
    output logic err,
    output logic scl_low,
    output logic sda_low,
    input logic sda_in
);

//SIGNALS

localparam N_CFG = 7;
localparam [1:0] C_START = 2'd0;
localparam [1:0] C_STOP = 2'd1;
localparam [1:0] C_WRITE = 2'd2;
localparam [1:0] C_READ = 2'd3;

typedef enum logic [2:0] {
    P_POWERUP,
    P_RESET,
    P_RSTWAIT,
    P_CFG,
    P_WHO,
    P_POLL,
    P_OUT
} phase_t;
phase_t phase;

logic [23:0] dcnt;
logic [2:0] sub;
logic [2:0] cfg_i;
logic [3:0] rd_i;
logic waiting;
logic [7:0] rbuf [0:14];

logic cmd_valid;
logic [1:0] cmd;
logic [7:0] wd;
logic nk;
logic busy, done, ack;
logic [7:0] rdata;

logic wr_phase;
logic [7:0] reg_addr, reg_dat;
logic [3:0] nbytes;
logic [2:0] last_sub;
logic [3:0] base;

//LOGIC

i2c_master #(.CLKS_PER_QTR(CLKS_PER_QTR)) i2c (
    .clk, .rst, .cmd_valid, .cmd, .wdata(wd), .nack(nk),
    .busy, .done, .rdata, .ack,
    .scl_low, .sda_low, .sda_in
);

assign wr_phase = (phase == P_RESET) || (phase == P_CFG);
assign nbytes = (phase == P_WHO) ? 4'd1 : 4'd15;
assign last_sub = wr_phase ? 3'd4 : 3'd6;

always_comb begin
    case (phase)
        P_RESET: begin
            reg_addr = 8'h6B;
            reg_dat = 8'h80;
        end
        P_CFG: begin
            case (cfg_i)
                0: {reg_addr, reg_dat} = {8'h6B, 8'h01};    // wake, pll clock
                1: {reg_addr, reg_dat} = {8'h19, 8'h00};    // sample rate divider 0
                2: {reg_addr, reg_dat} = {8'h1A, 8'h01};    // gyro dlpf, 1 kHz
                3: {reg_addr, reg_dat} = {8'h1B, 8'h00};    // gyro +-250 dps
                4: {reg_addr, reg_dat} = {8'h1C, 8'h00};    // accel +-2 g
                5: {reg_addr, reg_dat} = {8'h1D, 8'h01};    // accel dlpf, 1 kHz
                default: {reg_addr, reg_dat} = {8'h38, 8'h01};  // data ready enable
            endcase
        end
        P_WHO: begin
            reg_addr = 8'h75;
            reg_dat = 8'h00;
        end
        default: begin
            reg_addr = 8'h3A;
            reg_dat = 8'h00;
        end
    endcase
end

always_comb begin
    cmd = C_START;
    wd = 8'h00;
    nk = 0;
    if (wr_phase) begin
        case (sub)
            0: cmd = C_START;
            1: begin cmd = C_WRITE; wd = 8'hD0; end
            2: begin cmd = C_WRITE; wd = reg_addr; end
            3: begin cmd = C_WRITE; wd = reg_dat; end
            default: cmd = C_STOP;
        endcase
    end else begin
        case (sub)
            0: cmd = C_START;
            1: begin cmd = C_WRITE; wd = 8'hD0; end
            2: begin cmd = C_WRITE; wd = reg_addr; end
            3: cmd = C_START;
            4: begin cmd = C_WRITE; wd = 8'hD1; end
            5: begin cmd = C_READ; nk = (rd_i == nbytes - 1); end
            default: cmd = C_STOP;
        endcase
    end
end

always_comb begin
    case (axis)
        0: base = 1;
        1: base = 3;
        2: base = 5;
        3: base = 9;
        4: base = 11;
        default: base = 13;
    endcase
end

always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        phase <= P_POWERUP;
        dcnt <= 0;
        sub <= 0;
        cfg_i <= 0;
        rd_i <= 0;
        waiting <= 0;
        cmd_valid <= 0;
        s_valid <= 0;
        s_data <= 0;
        whoami_ok <= 0;
        err <= 0;
    end else begin
        s_valid <= 0;
        cmd_valid <= 0;
        case (phase)
            P_POWERUP: begin
                if (dcnt == POWERUP - 1) begin
                    dcnt <= 0;
                    sub <= 0;
                    phase <= P_RESET;
                end else begin
                    dcnt <= dcnt + 1;
                end
            end
            P_RSTWAIT: begin
                if (dcnt == RESETWAIT - 1) begin
                    dcnt <= 0;
                    sub <= 0;
                    cfg_i <= 0;
                    phase <= P_CFG;
                end else begin
                    dcnt <= dcnt + 1;
                end
            end
            P_OUT: begin
                if (rbuf[0][0]) begin
                    s_valid <= 1;
                    s_data <= {rbuf[base], rbuf[base + 1]};
                end
                sub <= 0;
                rd_i <= 0;
                phase <= P_POLL;
            end
            default: begin
                if (!waiting) begin
                    if (!busy) begin
                        cmd_valid <= 1;
                        waiting <= 1;
                    end
                end else if (done) begin
                    waiting <= 0;
                    if (cmd == C_WRITE && !ack) err <= 1;
                    if (cmd == C_READ) rbuf[rd_i] <= rdata;
                    if (sub == last_sub) begin
                        sub <= 0;
                        case (phase)
                            P_RESET: begin
                                dcnt <= 0;
                                phase <= P_RSTWAIT;
                            end
                            P_CFG: begin
                                if (cfg_i == N_CFG - 1) begin
                                    rd_i <= 0;
                                    phase <= P_WHO;
                                end else begin
                                    cfg_i <= cfg_i + 1;
                                end
                            end
                            P_WHO: begin
                                whoami_ok <= (rbuf[0] == 8'h70);
                                rd_i <= 0;
                                phase <= P_POLL;
                            end
                            default: phase <= P_OUT;
                        endcase
                    end else if (sub == 5 && !wr_phase) begin
                        if (rd_i == nbytes - 1) sub <= 6;
                        else rd_i <= rd_i + 1;
                    end else begin
                        sub <= sub + 1;
                    end
                end
            end
        endcase
    end
end

endmodule
