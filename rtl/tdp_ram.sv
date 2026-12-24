// RAM module

module tdp_ram(
    input logic clk,
    input logic we_a,
    input logic [7:0] addr_a,
    input logic [35:0] din_a,
    input logic we_b,
    input logic [7:0] addr_b,
    input logic [35:0] din_b,
    output logic [35:0] dout_a,
    output logic [35:0] dout_b
);

logic [35:0] mem [0:255];

always @(posedge clk) begin
    if (we_a) mem[addr_a] <= din_a;
    dout_a <= mem[addr_a];
end

always @(posedge clk) begin
    if (we_b) mem[addr_b] <= din_b;
    dout_b <= mem[addr_b];
end

endmodule