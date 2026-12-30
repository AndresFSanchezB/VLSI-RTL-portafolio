module sync_tb;
    reg clk = 0; //system clock
    reg async_reset = 1; //start with reset active
    reg async_signal = 0; // default async input
    wire synced_reset;
    wire synced_signal;


    //generate clock

    always #5 clk = ~clk;

    // instantiate DUT

    top_with_sync uut(
        .clk(clk),
        .async_reset(async_reset),
        .async_signal(async_signal),
        .synced_reset(synced_reset),
        .synced_signal(synced_signal)
    );

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, sync_tb);

        //deassert reset after some time
        #12;
        async_reset = 0;
        // inject asynchronous signal pulses
        #15;
        async_signal = 1;
        #3;
        async_signal = 0;
        #20;
        async_signal = 1;
        #2 
        async_signal = 0;
        #40;
        $finish;
    end
endmodule

