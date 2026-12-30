module sync_reset_ff(
    input clk,
    input rst, //active_high reset
    input d,
    output reg q
);

always @(posedge clk) begin
    if(rst) begin
        q <= 0;
    end
    else begin
        q <= d;
    end
end
endmodule
