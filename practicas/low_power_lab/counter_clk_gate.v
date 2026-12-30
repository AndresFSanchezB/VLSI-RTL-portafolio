module counter_clk_gate(
    input wire clk,
    input wire rst,
    input wire enable, //clock gate enable signal
    output reg [3:0] count
);

always @(posedge clk or posedge rst) begin
    if (rst)
        count <= 0;
    else if (enable)
        count <= count + 1;

end
endmodule
