module multiclk_tb;
    reg clk_fast = 0;
    reg clk_slow = 0;
    reg rst = 1;
    reg sel = 0;
    wire muxed_clk;
    wire clk_div4;

    //clock generation, clk_fast = 10ns period
    always #5 clk_fast = ~clk_fast;
    //clock generation, clk_slow = 20ns period
    always #10 clk_slow = ~clk_slow;


    //instantiate clock div
    clk_divider u_div(
        .clk_in(clk_fast),
        .rst(rst),
        .clk_out(clk_div4)
    );

    //instatntiate cock multiplexer
    clk_mux u_mux (
        .clk0(clk_fast),
        .clk1(clk_slow),
        .sel(sel),
        .clk_out(muxed_clk)
    );

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, multiclk_tb);

        // release reset
        #15 rst = 0;
        //toggle clock select after some time
        #60 sel = 1;
        #60 sel = 0;
        #100 $finish;
    end
endmodule
