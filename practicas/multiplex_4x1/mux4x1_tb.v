`timescale 1ns/1ps

module mux4x1_tb;
    reg [3:0] in;   
    reg [1:0] sel;
    wire out;

    mux4x1 uut (
        .in(in),
        .sel(sel),
        .out(out)
    );

    initial begin
        $display("GATE LEVEL MUX4x1 TEST");
        $display("SEL | IN    | OUT");
        $display("-------------------");

        in = 4'b1011;
        sel = 2'b00; #10 $display("%b  | %b | %b", sel, in, out);
        sel = 2'b01; #10 $display("%b  | %b | %b", sel, in, out);
        sel = 2'b10; #10 $display("%b  | %b | %b", sel, in, out);
        sel = 2'b11; #10 $display("%b  | %b | %b", sel, in, out);
        $finish;
    end

    initial begin
        $dumpfile("mux4x1_gatelevel.vcd");
        $dumpvars(0, mux4x1_tb);
    end

endmodule