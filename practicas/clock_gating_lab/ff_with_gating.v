module ff_with_gating(
    input wire clk,
    input wire rst,
    input wire   d,
    input wire enable,
    output reg q

);

reg gated_clk;

assign gated_clk = clk & enable;

always @(posedge gated_clk) begin
    if(rst) begin
        q <= 0;
    end
    else begin
        q <= d;
    end
end 
endmodule
