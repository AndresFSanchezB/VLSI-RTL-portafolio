module uart_stub(
    input clk, //clock input
    input rst_n, //active-low reset
    input tx_en, // transmit enable
    input [7:0] tx_data, // 8-bit transmit data
    output reg tx_done //transmit done flag
);

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        tx_done <= 0;
    end
    else if(tx_en) begin
        tx_done <= 1;
    end
    else begin
        tx_done <= 0;
    end
end
endmodule
