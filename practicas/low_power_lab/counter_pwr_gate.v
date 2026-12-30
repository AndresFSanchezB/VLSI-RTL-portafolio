module counter_pwr_gate(
    input wire clk,
    input wire rst,
    input wire power_on, // simulated power control
    output reg [3:0] count
);

always @(posedge clk or posedge rst) begin
    if (rst) begin
        count <= 0;
    end
    else if (power_on) begin //only increment if "powered"
        count <= count +1;
    end
    //else retin the last value like powered-off block

end
endmodule
