module jk_ff(
    input preset, //asynchronous reset (active high)
    input clk,
    input j,
    input k,
    output reg q,
    output qn
);

assign qn = ~q; // qn is not reg cause it wont depend on the clock andthe behv just the output q, that will do depend on the syncronous logic 

always @(posedge clk or posedge preset) begin
    if (preset)
        q <= 1'b1;
    else begin
        case ({j,k})
            2'b00: q <= q; // No change
            2'b01: q <= 1'b0; // Reset
            2'b10: q <= 1'b1; // Set
            2'b11: q <= ~q; // Toggle
        endcase
    end
end
endmodule
