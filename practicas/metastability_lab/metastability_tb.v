module metastability_tb;
reg clk;
reg async_in;
wire sample;


always #5 clk = ~clk;
//device under test instantiation

metastability dut(
    .clk(clk),
    .async_in(async_in),
    .sample(sample)
);

initial begin
    $dumpfile("dump.vcd");
    $dumpvars(0,"metastability_tb");

    #12 async_in = 1; // change async_in near clock edge
    #7 async_in = 0;
    #6 async_in = 1;
    #9 async_in = 0;
    #50 $finish;

end
endmodule

