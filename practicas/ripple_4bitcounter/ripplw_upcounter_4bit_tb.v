module ripple_upcounter_4bit_tb;
    reg clk;
    reg rst;
    wire [3:0] q;


    //4-bit ripple up counter instantiation

    ripple_upcounter_4bit uut(
        .clk(clk),
        .rst(rst),
        .q(q)
    );

    //clock generation
    always #5 clk = ~clk;
    initial begin
    clk = 0;
    rst = 1;
    //display signals
    $display("time\trst\tq");
    $monitor("%dns\t%b\t%b",$time, rst,q);
    //apply reset
    #10;
    rst = 0;
    #200;
    $finish;
end
initial begin
        $dumpfile("ripple_upcounter_4bit_tb.vcd");
        $dumpvars(0, ripple_upcounter_4bit_tb);
    end
endmodule
