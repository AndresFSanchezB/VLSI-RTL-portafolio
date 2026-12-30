module global_reset(
    input clk,
    input global_rst,
    input d1,
    input d2,
    output reg q1,
    output reg q2
);

always @(posedge clk) begin
    if(global_rst) begin
        q1 <= 0;
        q2 <= 0;
    end
    else begin
        q1 <= d1;
        q2 <= d2;
    end
end
endmodule
