`timescale 1ns/1ps

module half_adder(
    input a,
    input b,
    output sum,
    output carry
    
);


//primitive gate instantiation
xor u1(sum, a, b);
and u2(carry, a, b);

endmodule