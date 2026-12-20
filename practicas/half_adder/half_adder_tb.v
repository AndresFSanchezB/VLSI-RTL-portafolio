
module half_adder_tb;
    reg a;
    reg b;
    wire sum;
    wire carry;

    //instantiate dut

    half_adder uut(
        .a(a),
        .b(b),
        .sum(sum),
        .carry(carry)
    );

    initial begin
        

        $display("gate level half adder");
        $display("A B  | sum carry");
        $display("------------------");
        
        a = 0; b = 0; #10 $display("%b %b | %b    %b", a, b, sum, carry);
        a = 0; b = 1; #10 $display("%b %b | %b    %b", a, b, sum, carry);
        a = 1; b = 0; #10 $display("%b %b | %b    %b", a, b, sum, carry);
        a = 1; b = 1; #10 $display("%b %b | %b    %b", a, b, sum, carry);

        $finish;

    end

    initial begin
        $dumpfile("half_adder_gatelevel.vcd");
        $dumpvars(0, half_adder_tb);
    end
endmodule