//safely captures an asynchronous data input into the clk domain
module cdc_sync(
    input clk,  //destiantion clock
    input async_in, // asynchronous input signal
    output reg sync_out //synchronized output
);

reg stage1; //intermediate register

always @(posedge clk) begin
    stage1 <= async_in; //firrst ff capturs the async singal
    sync_out <= stage1; //second ff settles metastability
end
endmodule
