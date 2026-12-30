`timescale 1ns/1ps

// Self-checking testbench for the APB UART.
// - APB master that waits for PREADY, as the protocol requires
// - independent decoder on serial_out: checks start, data and stop bits
// - serial_in driven by the testbench, or looped back from serial_out
module tb_apb_uart;

    localparam CLK_PERIOD   = 40;           // 25 MHz
    localparam CLKS_PER_BIT = 217;          // 115,200 baud
    localparam BIT_TIME     = CLK_PERIOD * CLKS_PER_BIT;
    localparam TXDATA = 32'h00, RXDATA = 32'h04, STATUS = 32'h08;
    localparam N_LOOP = 20;

    reg         clk = 0, rst_n = 0;
    reg  [31:0] PADDR = 0, PWDATA = 0;
    reg         PWRITE = 0, PSEL = 0, PENABLE = 0;
    wire [31:0] PRDATA;
    wire        PREADY;
    wire        serial_out;
    reg         line_in = 1, loopback = 0;

    integer errors = 0, checks = 0;
    integer i, seed = 7;
    reg [31:0] rd;
    reg [7:0]  sent;

    apb_uart_top #(.CLKS_PER_BIT(CLKS_PER_BIT)) dut (
        .clk(clk), .rst_n(rst_n),
        .PADDR(PADDR), .PWDATA(PWDATA), .PWRITE(PWRITE), .PSEL(PSEL), .PENABLE(PENABLE),
        .PRDATA(PRDATA), .PREADY(PREADY),
        .serial_in(loopback ? serial_out : line_in),
        .serial_out(serial_out)
    );

    always #(CLK_PERIOD/2) clk = ~clk;

    initial begin
        #(BIT_TIME * 600);
        $display("FAIL: watchdog timeout");
        $fatal(1);
    end

    task check(input [31:0] actual, input [31:0] expected, input [8*40-1:0] what);
    begin
        checks = checks + 1;
        if (actual !== expected) begin
            errors = errors + 1;
            $display("ERROR %0s: got %h, expected %h (t = %0t)", what, actual, expected, $time);
        end
    end
    endtask

    // ---- APB master: setup, access, wait for PREADY ----
    task apb(input write, input [31:0] addr, input [31:0] data, output [31:0] q);
        integer cycles;
    begin
        @(posedge clk); #1;
        PSEL = 1; PENABLE = 0; PWRITE = write; PADDR = addr; PWDATA = data;
        @(posedge clk); #1;
        PENABLE = 1;
        cycles = 0;
        @(negedge clk);
        while (PREADY !== 1'b1 && cycles < 10) begin
            cycles = cycles + 1;
            @(negedge clk);
        end
        check(cycles, 1, "one wait state");
        q = PRDATA;
        @(posedge clk); #1;
        PSEL = 0; PENABLE = 0;
        @(negedge clk) check(PREADY, 0, "PREADY low after the transfer");
    end
    endtask

    task write_reg(input [31:0] addr, input [31:0] data);
        reg [31:0] unused;
        apb(1'b1, addr, data, unused);
    endtask

    task expect_reg(input [31:0] addr, input [31:0] expected, input [8*40-1:0] what);
        reg [31:0] q;
    begin
        apb(1'b0, addr, 0, q);
        check(q, expected, what);
    end
    endtask

    // each APB write must give exactly one tx_write pulse
    integer tx_pulses = 0;
    always @(posedge clk) if (dut.tx_write) tx_pulses = tx_pulses + 1;

    // ---- decoder of serial_out ----
    integer   frames = 0;
    reg [7:0] line_byte;
    integer   n;
    always @(negedge serial_out) if (rst_n) begin
        #(BIT_TIME/2) check(serial_out, 0, "start bit");
        for (n = 0; n < 8; n = n + 1) #(BIT_TIME) line_byte[n] = serial_out;
        #(BIT_TIME) check(serial_out, 1, "stop bit");
        frames = frames + 1;
    end

    // ---- frame driven into serial_in ----
    task drive_frame(input [7:0] data);
        integer k;
    begin
        line_in = 0; #(BIT_TIME);
        for (k = 0; k < 8; k = k + 1) begin line_in = data[k]; #(BIT_TIME); end
        line_in = 1; #(BIT_TIME);
    end
    endtask

    initial begin
        $dumpfile("apb_uart.vcd");
        $dumpvars(0, tb_apb_uart);

        repeat (4) @(posedge clk);
        #1 rst_n = 1;

        check(serial_out, 1, "line idle after reset");
        expect_reg(STATUS, 0, "status after reset");
        expect_reg(32'h0C, 0, "unmapped address reads 0");

        // transmit one byte; a second write while busy must be ignored
        write_reg(TXDATA, 32'hA5);
        expect_reg(STATUS, 3'b010, "tx_busy during the frame");
        write_reg(TXDATA, 32'hFF);
        check(tx_pulses, 2, "one tx_write pulse per APB write");
        #(BIT_TIME * 9);
        expect_reg(STATUS, 3'b010, "tx_busy still set in the stop bit");
        #(BIT_TIME * 2);
        expect_reg(STATUS, 3'b000, "tx_busy clears after the frame");
        check(line_byte, 8'hA5, "byte on the line");
        #(BIT_TIME * 11);
        check(frames, 1, "write while busy sends nothing");

        // receive a byte driven by the testbench
        drive_frame(8'h3C);
        #(BIT_TIME);
        expect_reg(STATUS, 3'b001, "rx_valid after a byte");
        expect_reg(RXDATA, 8'h3C, "received byte");
        expect_reg(STATUS, 3'b000, "reading RXDATA clears rx_valid");

        // three bytes without reading: overrun stays set, the last byte is kept
        drive_frame(8'h11); #(BIT_TIME);
        drive_frame(8'h22); #(BIT_TIME);
        drive_frame(8'h33); #(BIT_TIME);
        expect_reg(STATUS, 3'b101, "overrun");
        expect_reg(RXDATA, 8'h33, "last byte after overrun");
        expect_reg(STATUS, 3'b000, "reading RXDATA clears overrun");

        // loopback: transmitter to receiver, corner and random bytes
        loopback = 1;
        for (i = 0; i < N_LOOP; i = i + 1) begin
            sent = (i == 0) ? 8'h00 : (i == 1) ? 8'hFF : $random(seed);
            write_reg(TXDATA, {24'h0, sent});
            #(BIT_TIME * 12);
            check(line_byte, sent, "loopback: byte on the line");
            expect_reg(STATUS, 3'b001, "loopback: rx_valid");
            expect_reg(RXDATA, {24'h0, sent}, "loopback: received byte");
        end
        check(frames, 1 + N_LOOP, "total frames");

        if (errors != 0) begin
            $display("FAIL: %0d of %0d APB UART checks failed", errors, checks);
            $fatal(1);
        end
        $display("PASS: all %0d APB UART checks passed", checks);
        $finish;
    end

endmodule
