`timescale 1ns/1ps

// APB UART: register bridge, transmitter and the receiver of project 06.
module apb_uart_top
#(
    parameter integer CLKS_PER_BIT = 217    // 115,200 baud at 25 MHz
)
(
    input wire         clk,
    input wire         rst_n,
    input wire  [31:0] PADDR,
    input wire  [31:0] PWDATA,
    input wire         PWRITE,
    input wire         PSEL,
    input wire         PENABLE,
    output wire [31:0] PRDATA,
    output wire        PREADY,

    input wire         serial_in,
    output wire        serial_out
);

wire [7:0] tx_data;
wire [7:0] rx_data;
wire       tx_write;
wire       tx_busy;
wire       rx_ready;

apb_uart_bridge bridge (
    .clk(clk),           .rst_n(rst_n),
    .PADDR(PADDR),       .PWDATA(PWDATA),
    .PWRITE(PWRITE),     .PSEL(PSEL),
    .PENABLE(PENABLE),   .PRDATA(PRDATA),
    .PREADY(PREADY),
    .tx_data(tx_data),   .tx_write(tx_write),
    .tx_busy(tx_busy),
    .rx_data(rx_data),   .rx_ready(rx_ready)
);

uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) tx (
    .clk(clk),           .rst_n(rst_n),
    .tx_data(tx_data),   .tx_write(tx_write),
    .serial_out(serial_out),
    .tx_busy(tx_busy)
);

uart_receiver #(.CLKS_PER_BIT(CLKS_PER_BIT)) rx (
    .clk(clk),           .rst_n(rst_n),
    .serial_in(serial_in),
    .data_out(rx_data),  .data_ready(rx_ready)
);

endmodule
