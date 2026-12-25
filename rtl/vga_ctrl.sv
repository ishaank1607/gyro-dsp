// VGA timing module, 640x480 at about 60 Hz

module vga_ctrl (
    input logic clk,
    input logic rst,
    output logic pix_en,
    output logic [9:0] x,
    output logic [9:0] y,
    output logic active,
    output logic hsync,
    output logic vsync
);

//SIGNALS

logic [1:0] div;

//LOGIC

always_ff @(posedge clk or posedge rst) begin
    if (rst) div <= 0;
    else div <= div + 1;
end

assign pix_en = (div == 3);         // 25 MHz pixel rate from 100 MHz

always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        x <= 0;
        y <= 0;
    end else if (pix_en) begin
        if (x == 799) begin
            x <= 0;
            if (y == 524) y <= 0;
            else y <= y + 1;
        end else begin
            x <= x + 1;
        end
    end
end

assign active = (x < 640) && (y < 480);
assign hsync = ~((x >= 656) && (x < 752));
assign vsync = ~((y >= 490) && (y < 492));

endmodule
