// Log scale module

module log_scale (
    input logic clk,
    input logic [35:0] val,
    output logic [8:0] height
);

//SIGNALS

logic [5:0] pos;        // position of the leading one
logic [35:0] sh;        // val shifted so the leading one is at bit 3
logic [2:0] frac;       // 3 bits after the leading one

//LOGIC

always_comb begin
    pos = 0;
    for (int i = 0; i < 36; i++) begin
        if (val[i]) pos = i;
    end
    sh = (pos >= 3) ? (val >> (pos - 3)) : (val << (3 - pos));
    frac = sh[2:0];
end

always_ff @(posedge clk) begin
    if (val == 0) height <= 0;
    else height <= {pos, 3'b000} + frac;        // 8 steps per octave
end

endmodule
