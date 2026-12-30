`timescale 1ns/1ps

// Self-checking testbench for the reset and data synchronizers.
// Inputs change away from the rising edge, so the expected latency is exact.
// RTL simulation does not model metastability: this checks behavior and latency.
module tb_synchronizers;

    reg  clk = 0;
    reg  async_reset  = 0;
    reg  async_signal = 0;
    wire synced_reset;
    wire synced_signal;     // two-flop synchronizer
    wire synced_signal3;    // three-flop synchronizer

    integer errors = 0;
    integer checks = 0;

    top_with_sync dut (
        .clk(clk),
        .async_reset(async_reset),
        .async_signal(async_signal),
        .synced_reset(synced_reset),
        .synced_signal(synced_signal)
    );

    sync3_stage dut3 (
        .clk(clk),
        .async_in(async_signal),
        .sync_out(synced_signal3)
    );

    always #5 clk = ~clk;

    task check(input actual, input expected, input [8*48-1:0] what);
    begin
        checks = checks + 1;
        if (actual !== expected) begin
            errors = errors + 1;
            $display("ERROR %0s: got %b, expected %b (t = %0t)", what, actual, expected, $time);
        end
    end
    endtask

    // wait one rising edge and let the outputs settle
    task edge_and_settle;
    begin
        @(posedge clk);
        #1;
    end
    endtask

    // drive a level and check on which edge each synchronizer follows it
    task check_latency(input level);
    begin
        @(negedge clk);
        async_signal = level;
        edge_and_settle;
        check(synced_signal,  ~level, "2-flop after 1 edge");
        check(synced_signal3, ~level, "3-flop after 1 edge");
        edge_and_settle;
        check(synced_signal,   level, "2-flop after 2 edges");
        check(synced_signal3, ~level, "3-flop after 2 edges");
        edge_and_settle;
        check(synced_signal,   level, "2-flop after 3 edges");
        check(synced_signal3,  level, "3-flop after 3 edges");
    end
    endtask

    initial begin
        $dumpfile("synchronizers.vcd");
        $dumpvars(0, tb_synchronizers);

        repeat (4) @(posedge clk);

        // reset asserts at once, without waiting for a clock edge
        @(negedge clk);
        #1 async_reset = 1;
        #1 check(synced_reset, 1'b1, "reset asserts asynchronously");

        // and is released on the second rising edge
        repeat (2) @(negedge clk);
        async_reset = 0;
        #1 check(synced_reset, 1'b1, "reset held before the clock edge");
        edge_and_settle;
        check(synced_reset, 1'b1, "reset held after 1 edge");
        edge_and_settle;
        check(synced_reset, 1'b0, "reset released after 2 edges");

        // a reset pulse that falls between two edges is still caught
        @(negedge clk);
        #1 async_reset = 1;
        #1 async_reset = 0;
        #1 check(synced_reset, 1'b1, "short reset pulse is caught");
        repeat (2) edge_and_settle;
        check(synced_reset, 1'b0, "released after the short pulse");

        // data latency, both directions
        check_latency(1'b1);
        check_latency(1'b0);

        // a data pulse that falls between two edges is lost: a synchronizer
        // needs the input to be held for longer than one clock period
        @(negedge clk);
        #1 async_signal = 1;
        #2 async_signal = 0;
        repeat (4) begin
            edge_and_settle;
            check(synced_signal,  1'b0, "2-flop ignores a short pulse");
            check(synced_signal3, 1'b0, "3-flop ignores a short pulse");
        end

        if (errors != 0) begin
            $display("FAIL: %0d of %0d synchronizer checks failed", errors, checks);
            $fatal(1);
        end
        $display("PASS: all %0d synchronizer checks passed", checks);
        $finish;
    end

endmodule
