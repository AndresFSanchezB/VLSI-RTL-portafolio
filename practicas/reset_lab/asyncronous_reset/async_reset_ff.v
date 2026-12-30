module asyn_reset_ff(
    input clk,
    input rst_n,
    input d,
    output reg q
);

//Reset has priority and is sampled on negative edge
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        q <= 0;
    end
    else begin
        q <= d;
    end
end
endmodule
