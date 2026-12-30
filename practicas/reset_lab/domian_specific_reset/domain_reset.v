module domain_reset(
    input clk1,
    input clk2,
    input rst1,
    input rst2,
    input d1,
    input d2,
    output reg q1,
    output reg q2
);

always @(posedge clk1) begin
    if(rst1) begin
        q1 <= 0;
    end
    else begin
        q1 <= d1;
    end
end

always @(posedge clk2) begin
    if(rst2) begin
        q2 <= 0;
    end
    else begin
        q2 <= d2;
    end
end
endmodule
