// behavioral MPU6500 model for simulation

module mpu_model #(
    parameter PERIOD = 60000        // clocks between new samples
)(
    inout tri1 sda,
    input tri1 scl
);

    typedef enum int {
        IDLE,
        ADDR,
        ADDR_ACK,
        REGPTR,
        REGPTR_ACK,
        WDATA,
        WDATA_ACK,
        RDATA,
        RACK
    } state_t;
    state_t state = IDLE;

    logic sda_low = 0;
    logic [7:0] regs [0:127];
    logic [7:0] ptr = 0;
    logic [7:0] sh = 0;
    logic rw = 0;
    logic master_nack = 0;
    int bit_cnt = 0;
    int n = 0;

    assign sda = sda_low ? 1'b0 : 1'bz;

    initial begin
        for (int i = 0; i < 128; i++) regs[i] = 0;
        regs[8'h75] = 8'h70;
    end

    // new sample every PERIOD clocks, applied between transactions
    initial begin
        forever begin
            #(PERIOD * 10);
            wait (state == IDLE);
            n++;
            {regs[8'h3B], regs[8'h3C]} = n;
            {regs[8'h3D], regs[8'h3E]} = -n;
            {regs[8'h3F], regs[8'h40]} = 3 * n;
            {regs[8'h43], regs[8'h44]} = 100 + n;
            {regs[8'h45], regs[8'h46]} = 200 + n;
            {regs[8'h47], regs[8'h48]} = 300 + n;
            regs[8'h3A] = 8'h01;
        end
    end

    always @(negedge sda) begin
        if (scl === 1'b1) begin
            state = ADDR;
            bit_cnt = 0;
            sh = 0;
        end
    end

    always @(posedge sda) begin
        if (scl === 1'b1) begin
            state = IDLE;
            sda_low = 0;
        end
    end

    always @(posedge scl) begin
        case (state)
            ADDR, REGPTR, WDATA: begin
                sh = {sh[6:0], sda};
                bit_cnt = bit_cnt + 1;
            end
            RACK: master_nack = sda;
            default: ;
        endcase
    end

    always @(negedge scl) begin
        case (state)
            ADDR: begin
                if (bit_cnt == 8) begin
                    rw = sh[0];
                    bit_cnt = 0;
                    if (sh[7:1] == 7'h68) begin
                        sda_low = 1;
                        state = ADDR_ACK;
                    end else begin
                        state = IDLE;
                    end
                end
            end
            ADDR_ACK: begin
                sda_low = 0;
                bit_cnt = 0;
                if (rw) begin
                    state = RDATA;
                    sda_low = ~regs[ptr][7];
                end else begin
                    state = REGPTR;
                end
            end
            REGPTR: begin
                if (bit_cnt == 8) begin
                    ptr = sh;
                    bit_cnt = 0;
                    sda_low = 1;
                    state = REGPTR_ACK;
                end
            end
            REGPTR_ACK: begin
                sda_low = 0;
                bit_cnt = 0;
                state = WDATA;
            end
            WDATA: begin
                if (bit_cnt == 8) begin
                    regs[ptr] = sh;
                    ptr = ptr + 1;
                    bit_cnt = 0;
                    sda_low = 1;
                    state = WDATA_ACK;
                end
            end
            WDATA_ACK: begin
                sda_low = 0;
                bit_cnt = 0;
                state = WDATA;
            end
            RDATA: begin
                bit_cnt = bit_cnt + 1;
                if (bit_cnt == 8) begin
                    sda_low = 0;
                    if (ptr == 8'h3A) regs[8'h3A] = 0;      // reading INT_STATUS clears it
                    state = RACK;
                end else begin
                    sda_low = ~regs[ptr][7 - bit_cnt];
                end
            end
            RACK: begin
                if (master_nack) begin
                    state = IDLE;
                    sda_low = 0;
                end else begin
                    ptr = ptr + 1;
                    bit_cnt = 0;
                    state = RDATA;
                    sda_low = ~regs[ptr][7];
                end
            end
            default: ;
        endcase
    end

endmodule
