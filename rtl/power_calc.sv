// Power calc module

module power_calc (
    input logic clk,
    input logic signed [17:0] re,
    input logic signed [17:0] im,
    output logic [35:0] power
);

//SIGNALS

logic signed [35:0] re_sq;      // re*re
logic signed [35:0] im_sq;      // im*im

//LOGIC

always_ff @(posedge clk) begin
    re_sq <= re * re;
    im_sq <= im * im;
end

always_ff @(posedge clk) begin
    power <= re_sq + im_sq;
end

endmodule
