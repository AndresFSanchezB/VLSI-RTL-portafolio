module low_power_tb;
    reg clk = 0;
    reg rst = 1;
    reg enable = 0;
    reg power_on = 0;
    wire [3:0] count_base, count_clk_gate, count_pwr_gate;


    always #5 clk = ~clk;

    //instantiation of the counters

    counter_baseline c_baseline(
        .clk(clk),
        .rst(rst),
        .count(count_base)
    );

    counter_clk_gate c_clock(
        .clk(clk),
        .rst(rst),
        .enable(enable),
        .count(count_clk_gate)
    );

    counter_pwr_gate c_power(
        .clk(clk),
        .rst(rst),
        .power_on(power_on),
        .count(count_pwr_gate)
    );

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, low_power_tb);

        //reset pulse
        #10 rst = 0;
        // all counters run ten cycles
        #10 enable = 1; power_on = 1; //all active
        #30 enable = 0; //clock gate stops, baseline keeps going
        #20 power_on = 0; // power-gated freezes
        #20 enable = 1; power_on =1; // all active again
        #40 $finish;
    end
endmodule
