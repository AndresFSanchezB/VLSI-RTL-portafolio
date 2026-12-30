module cdc_syncronizer_tb;
reg clk = 0;
reg async_in = 0;
wire synced;

//clock generation
always #5 clk = ~clk;

//instantiate DUT
cdc_syncronizer dut(
    .clk(clk),
    .async_in(async_in),
    .synced(synced)
);

//apply transitions not aligned to clk

initial begin
    $dumpfile("dump.vcd");
    $dumpvars(0,"cdc_syncronizer_tb");

    #12 async_in = 1; // change async_in near clock edge
    #7 async_in = 0;
    #6 async_in = 1;
    #9 async_in = 0;
    #50 $finish;

end
endmodule