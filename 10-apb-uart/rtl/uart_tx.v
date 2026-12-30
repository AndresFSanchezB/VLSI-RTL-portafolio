`timescale 1ns/1ps

// 8N1 UART transmitter: start bit, 8 data bits (LSB first), stop bit.
// A write while the transmitter is busy is ignored.
module uart_tx
#(
    parameter integer CLKS_PER_BIT = 217
)
(
    input  wire       clk,
    input  wire       rst_n,
    input  wire [7:0] tx_data,
    input  wire       tx_write,
    output wire       serial_out,
    output reg        tx_busy
);

reg [9:0]  shifter;     // {stop, data[7:0], start}, sent from bit 0
reg [3:0]  bits_left;
reg [15:0] clk_count;

assign serial_out = shifter[0];

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        shifter   <= 10'h3FF;       // idle line is high
        bits_left <= 4'd0;
        clk_count <= 16'd0;
        tx_busy   <= 1'b0;
    end
    else if (!tx_busy) begin
        if (tx_write) begin
            shifter   <= {1'b1, tx_data, 1'b0};
            bits_left <= 4'd10;
            clk_count <= 16'd0;
            tx_busy   <= 1'b1;
        end
    end
    else if (clk_count == CLKS_PER_BIT - 1) begin
        clk_count <= 16'd0;
        shifter   <= {1'b1, shifter[9:1]};
        bits_left <= bits_left - 4'd1;
        if (bits_left == 4'd1)
            tx_busy <= 1'b0;
    end
    else
        clk_count <= clk_count + 16'd1;
end

endmodule
