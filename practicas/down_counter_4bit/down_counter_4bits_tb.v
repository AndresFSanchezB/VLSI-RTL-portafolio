module down_counter_4bits_tb;
    reg clk;
    reg rst;
    wire [3:0] count;


    down_counter_4bits uut(
        .clk(clk),
        .rst(rst),
        .count(count)
    );


    always #5 clk = ~clk;

    initial begin
        clk = 0;
        $monitor("time=%t | rst = %b | count = %b",$time,rst,count);
        rst = 1;
        #10;
        rst = 0;
        #200;

        $finish;

    end


    //dump waves
    initial begin
        $dumpfile("down_counter_4bits_tb.vcd");
        $dumpvars(0, down_counter_4bits_tb);
    end

endmodule