module fourbit_upcounter_tb;
    reg clk;
    reg rst;
    wire [3:0] count;

    fourbit_upcounter uut(
        .clk(clk),
        .rst(rst),
        .count(count)
    );

    // clock generation 
    always #5 clk = ~clk;

    initial begin
        $monitor("time=%t | rst = %b | count = %b",$time,rst,count);
        rst = 1;
        #10;
        rst = 0;
        #200;

        $finish;

    end


    //dump waves
    initial begin
        $dumpfile("fourbit_upcounter_tb.vcd");
        $dumpvars(0, fourbit_upcounter_tb);
    end

endmodule
