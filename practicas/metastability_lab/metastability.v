module metastability(
    input clk,
    input async_in,
    output reg sample // sampled output may go metastable

);

always @(posedge clk) begin
    sample <= async_in;
end
endmodule
