module ff_no_gating(
    input wire clk,
    input wire rst,
    input wire   d,

    output reg q
);

always @(posedge clk) begin
    if(rst)begin
        q <= 0;
    end
    else begin
        q <= d;
    end
end
endmodule
