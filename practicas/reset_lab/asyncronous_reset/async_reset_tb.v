module async_reset_tb;
reg clk = 0;
reg d = 0;
reg rst_n =1;
wire q;

asyn_reset_ff uut(
    .clk(clk),
    .rst_n(rst_n),
    .d(d),
    .q(q)

);

always #5 clk = ~clk;

initial begin
    $dumpfile("async_reset.vcd");
    $dumpvars(0,"async_reset_tb");

    d=1;
    #8;
    rst_n = 0; // trigger async reset mid-cycle
    #4;
    rst_n=1;
    #20;
    $finish;
end
endmodule
