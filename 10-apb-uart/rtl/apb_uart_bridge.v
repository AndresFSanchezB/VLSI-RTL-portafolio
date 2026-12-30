`timescale 1ns/1ps

// APB slave with the UART registers. Every transfer takes one wait state.
//
// 0x00  TXDATA  (W)  [7:0] byte to send; ignored while tx_busy = 1
// 0x04  RXDATA  (R)  [7:0] last byte received; reading it clears rx_valid and overrun
// 0x08  STATUS  (R)  [0] rx_valid  [1] tx_busy  [2] overrun
module apb_uart_bridge(
    input wire        clk,
    input wire        rst_n,

    // APB
    input wire [31:0] PADDR,
    input wire [31:0] PWDATA,
    input wire        PWRITE,
    input wire        PSEL,
    input wire        PENABLE,
    output reg [31:0] PRDATA,
    output reg        PREADY,

    // UART
    output reg [7:0]  tx_data,
    output reg        tx_write,
    input wire        tx_busy,
    input wire [7:0]  rx_data,
    input wire        rx_ready      // one-cycle pulse per byte
);

reg rx_valid;
reg overrun;

// !PREADY makes the access happen once: in the cycle where PREADY is high,
// PSEL and PENABLE are still high and would start the same access again.
wire access  = PSEL && PENABLE && !PREADY;
wire rx_read = access && !PWRITE && PADDR[7:0] == 8'h04;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        PREADY   <= 1'b0;
        PRDATA   <= 32'h0;
        tx_data  <= 8'h0;
        tx_write <= 1'b0;
    end
    else begin
        PREADY   <= access;
        tx_write <= 1'b0;

        if (access && PWRITE) begin
            if (PADDR[7:0] == 8'h00) begin
                tx_data  <= PWDATA[7:0];
                tx_write <= 1'b1;
            end
        end
        else if (access) begin
            case (PADDR[7:0])
                8'h04:   PRDATA <= {24'h0, rx_data};
                8'h08:   PRDATA <= {29'h0, overrun, tx_busy, rx_valid};
                default: PRDATA <= 32'h0;
            endcase
        end
    end
end

// rx_ready lasts one cycle, so software needs a flag that stays set.
// If a byte arrives in the same cycle as the read, the new byte wins.
always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        rx_valid <= 1'b0;
        overrun  <= 1'b0;
    end
    else if (rx_ready) begin
        rx_valid <= 1'b1;
        overrun  <= (rx_valid || overrun) && !rx_read;
    end
    else if (rx_read) begin
        rx_valid <= 1'b0;
        overrun  <= 1'b0;
    end
end

endmodule
