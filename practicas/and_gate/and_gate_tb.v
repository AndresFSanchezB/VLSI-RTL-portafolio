module and_gate_tb;
    reg a;
    reg b;
    wire out;

    and_gate_design uut (
        .a(a),
        .b(b),
        .out(out)
    );

initial begin
    $display(" time | a b | out");
    $monitor("%5t | %b %b | %b", $time, a, b, out);

    $dumpfile("and_gate.vcd");
    $dumpvars(0, and_gate_tb);

    a = 0;
    b = 0;
    #10;
    a = 0;
    b = 1;
    #10;
    a = 1;
    b = 0;
    #10;
    a = 1;
    b = 1;
    #10;

    $finish;
end
endmodule