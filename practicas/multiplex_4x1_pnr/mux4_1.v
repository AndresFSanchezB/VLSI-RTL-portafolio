`timescale 1ns/1ps

module mux4x1(
    input [3:0] in,
    input [1:0] sel,
    output out
);

wire not_so, not_s1;
wire and_0, and_1, and_2, and_3;

// Invert the select lines
not (not_so, sel[0]);
not (not_s1, sel[1]);

// AND gates for each input
and (and_0, in[0], not_so, not_s1);     
and (and_1, in[1], sel[0], not_s1);
and (and_2, in[2], not_so, sel[1]);
and (and_3, in[3], sel[0], sel[1]);

// OR gate to combine the outputs of the AND gates
or (out, and_0, and_1, and_2, and_3 );

endmodule
