`timescale 1ns/1ps

//Self-checking testbench for the APB countdown timer.
//APB signals are driven on the falling edge so the DUT samples them
//cleanly on the rising edge. Any failed check ends the run with $fatal.
module apb_timer_tb;

    localparam CLK_PERIOD = 10;

    //apb interface
    reg pclk = 0;              //initialized: a 4-state simulator would keep X otherwise
    reg presetn = 0;
    reg psel = 0;
    reg penable = 0;
    reg pwrite = 0;
    reg [7:0] paddr = 0;
    reg [31:0] pwdata = 0;
    wire [31:0] prdata;
    wire        timer_done;

    integer errors = 0;
    time    t_start;           //rising edge on which the start write is taken
    time    t_done;

    //dut instance
    apb_timer dut(
        .pclk(pclk),
        .presetn(presetn),
        .psel(psel),
        .penable(penable),
        .pwrite(pwrite),
        .paddr(paddr),
        .pwdata(pwdata),
        .prdata(prdata),
        .timer_done(timer_done)
    );

    //clock generation
    always #(CLK_PERIOD/2) pclk = ~pclk;

    //watchdog: a timer that never finishes must not hang the run
    initial begin
        #100000;
        $fatal(1, "FAIL: watchdog timeout");
    end

    //apb write task (setup phase, then access phase)
    task apb_write(input [7:0] addrs, input [31:0] data);
    begin
        @(negedge pclk);
        psel = 1; pwrite = 1; penable = 0; paddr = addrs; pwdata = data;
        @(negedge pclk);
        penable = 1;
        @(posedge pclk);
        t_start = $time;       //the DUT takes the write on this edge
        @(negedge pclk);
        psel = 0; penable = 0; pwrite = 0;
    end
    endtask

    //apb read task: compares the read data with the expected value
    task apb_check(input [7:0] addrs, input [31:0] expected, input [8*24-1:0] what);
    begin
        @(negedge pclk);
        psel = 1; pwrite = 0; penable = 0; paddr = addrs;
        @(negedge pclk);
        penable = 1;
        #1;
        if(prdata !== expected) begin
            errors = errors + 1;
            $display("ERROR %0s: read [0x%0h] = %0d, expected %0d", what, addrs, prdata, expected);
        end
        else
            $display("ok    %0s: read [0x%0h] = %0d", what, addrs, prdata);
        @(negedge pclk);
        psel = 0; penable = 0;
    end
    endtask

    //start a countdown of n cycles and check when timer_done rises
    task run_and_check(input [7:0] n);
    integer cycles;
    begin
        apb_write(8'h00, n);
        apb_write(8'h04, 1);
        apb_check(8'h08, 0, "status cleared on start");
        @(posedge timer_done);
        t_done = $time;
        cycles = (t_done - t_start) / CLK_PERIOD;
        //load on the start edge, n decrements, then one cycle to flag done
        if(cycles !== n + 1) begin
            errors = errors + 1;
            $display("ERROR load %0d: timer_done after %0d cycles, expected %0d", n, cycles, n + 1);
        end
        else
            $display("ok    load %0d: timer_done after %0d cycles", n, cycles);
        apb_check(8'h08, 1, "status set when done");
        apb_check(8'h04, 0, "timer stopped when done");
    end
    endtask

    //test sequence
    initial begin
        $dumpfile("apb_timer.vcd");
        $dumpvars(0, apb_timer_tb);

        //apply reset
        #(2*CLK_PERIOD) presetn = 1;
        apb_check(8'h08, 0, "status after reset");
        apb_check(8'h04, 0, "control after reset");

        //load register reads back
        apb_write(8'h00, 5);
        apb_check(8'h00, 5, "load register");

        //countdowns: the second one must use the new value, not the old one
        run_and_check(5);
        run_and_check(3);
        run_and_check(10);

        //stop: writing 0 to control halts the countdown before it ends
        apb_write(8'h00, 20);
        apb_write(8'h04, 1);
        repeat (5) @(posedge pclk);
        apb_write(8'h04, 0);
        apb_check(8'h04, 0, "control after stop");
        repeat (30) @(posedge pclk);
        apb_check(8'h08, 0, "no done after stop");

        if(errors == 0)
            $display("PASS: all APB timer checks passed");
        else
            $fatal(1, "FAIL: %0d APB timer checks failed", errors);
        $finish;
    end
endmodule
