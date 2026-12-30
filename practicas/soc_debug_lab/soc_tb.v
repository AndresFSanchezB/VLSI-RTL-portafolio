module soc_tb;
    reg clk = 0;
    reg rst_n = 0;
    reg [3:0] in1,in2;
    reg sel;
    reg tx_en;
    wire tx_done;
    wire [3:0] alu_out;
    
    //clock generation
    always #5 clk = ~clk;

    //instantiate DUT
    soc_top uut(
        .clk(clk),
        .rst_n(rst_n),
        .in1(in1),
        .in2(in2),
        .sel(sel),
        .tx_en(tx_en),
        .tx_done(tx_done),
        .alu_out(alu_out)
    );

    initial begin
        $dumpfile("soc_debug.vcd");
        $dumpvars(0, soc_tb);

        //apply reset
        #10;
        rst_n = 1;
        // test 1: ADD 4+3 = 7, expect UART transmit 8'b00000111
        in1 = 4; in2 = 3; sel =1; tx_en = 1;
        #10 tx_en=0;
        // test 2 AND 6&5 = 4, expect UART to transmit 8'b00000100
        #20 in1 = 6; in2 = 5; sel = 0; tx_en = 1;
        #10 tx_en = 0;
        #40 $finish;
    end
endmodule
