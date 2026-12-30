// converts an asynchronous reset into a safe, glitch-free synchronous reset
module reset_sync(
    input clk,  //destiantion clock domain
    input async_reset, //asynchronous reset input
    output reg sync_reset //synchronous reset output

);

reg sync_ff1; //first ff for capturing the async_reset signal

//use both posedge clk or posedge async_reset for immediate assertion
always @(posedge clk or posedge async_reset) begin
    if(async_reset) begin
        //immediate assertion of reset in both ff
        sync_ff1 <= 1'b1;
        sync_reset <= 1'b1;
    end
    else begin
        // deassertion happens synchronously across clock edges
        sync_ff1 <= 1'b0;
        sync_reset <= sync_ff1;

    end
end
endmodule
