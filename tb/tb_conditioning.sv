//tb for conditioning

`timescale 1ns/1ps

module tb_conditioning;

    logic clk;
    logic rst;
    logic s_valid;
    logic m_valid;
    logic signed [15:0] s_data;
    logic signed [15:0] m_data;
    logic signed [15:0] vec [0:255]; //samples from input.mem
    logic signed [15:0] expected [0:255];
    int out_count = 0;

    conditioning dut (.*);

    // 100 MHz clock
    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        $readmemh("C:/Users/ekwan/IshaanProjects/gyro-dsp/tb/vectors/input.mem", vec);
        $readmemh("C:/Users/ekwan/IshaanProjects/gyro-dsp/tb/vectors/cond.mem", expected);

        rst = 1;
        s_valid = 0;
        s_data = 0;
        repeat (3) @(negedge clk);    
        rst = 0;                      
        @(negedge clk);               

        
        for (int frame = 0; frame < 2; frame++) begin
            out_count = 0;
            for (int i = 0; i < 256; i++) begin
                s_valid = 1;
                s_data = vec[i];
                @(negedge clk);
            end
            s_valid = 0;
            repeat (300) @(negedge clk); //wait for all outputs to be produced
            
            if(out_count !== 256) $error("out_count = %0d", out_count);
            s_valid = 0;
            @(negedge clk);

            if (dut.sum !== 4097488) $error("sum = %0d", dut.sum);
            if (dut.cur !== dut.FILL) $error("cur = %0d",dut.cur);

            //randomly chosen dut.mem entries to check against vec
            if (dut.mem[0] !== vec[0]) $error("mem[0] = %0d", dut.mem[0]);
            if (dut.mem[128] !== vec[128]) $error("mem[128] = %0d", dut.mem[128]);
            if (dut.mem[223] !== vec[223]) $error("mem[223] = %0d", dut.mem[223]);
            
            repeat (300) @(negedge clk);
        end

        $display("done");
        $finish;
    end

always @(negedge clk) begin
    if (m_valid) begin
        if (m_data !== expected[out_count])
            $error("sample %0d: m_data = %0d, expected = %0d", out_count, m_data, expected[out_count]);
        out_count++;
    end
end
    

endmodule