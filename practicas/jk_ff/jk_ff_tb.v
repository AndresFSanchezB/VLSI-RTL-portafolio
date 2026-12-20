`timescale 1ns/1ps

module jk_ff_tb;
    reg preset;
    reg clk;
    reg j;
    reg k;
    wire q;
    wire qn;

    jk_ff uut (
        .preset(preset),
        .clk(clk),
        .j(j),
        .k(k),
        .q(q),
        .qn(qn)
    );

    // clock generation
    always #5 clk = ~clk;

    //monitor the input and output

    initial begin
        $monitor("%0t| preset=%b, clk=%b, j=%b, k=%b, q=%b, qn=%b", $time, preset, clk, j, k, q, qn);
    end

    initial begin
        
        // Initialize inputs
        preset = 1;
        clk = 0;
        j = 0;
        k = 0;
        // hold reset for a while
        #7;      // not aligned with clock edge.

        preset = 0; // Deassert reset

        // Apply jk combinations
        #10 j = 0; k = 0; // hold
        #10 j = 0; k = 1; // reset
        #10 j = 1; k = 0; // set
        #10 j = 1; k = 1; // toggle
        #10 j = 1; k = 1; // toggle again

        // assert async reset in the middle of clock cycle
        #3 preset = 1; // assert reset asynchronously
        #4 preset = 0; // deassert reset asynchronously
        #20 $finish;
    end 

    //dump waves
    initial begin
        $dumpfile("jk_ff_tb.vcd");
        $dumpvars(0, jk_ff_tb);
    end

endmodule