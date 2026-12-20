module ripple_upcounter_4bit(
    input clk,
    input rst,
    output [3:0] q
);

wire q_out0,q_out1,q_out2,q_out3;
assign q = {q_out3,q_out2,q_out1,q_out0};

//tff instatntiation
tff tff0(
    .clk(clk),
    .rst(rst),
    .q(q_out0)
);
tff tff1(
    .clk(~q_out0),
    .rst(rst),
    .q(q_out1)
);
tff tff2(
    .clk(~q_out1),
    .rst(rst),
    .q(q_out2)
);
tff tff3(
    .clk(~q_out2),
    .rst(rst),
    .q(q_out3)
);
endmodule