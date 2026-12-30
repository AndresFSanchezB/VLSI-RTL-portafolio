module top_with_sync(
    input clk,  //main clock
    input async_reset, // global asynchronous reset
    input async_signal, // cdc input from another domain

    output synced_reset, //cleaned reset
    output synced_signal //cleaned signal
);

//instantiate the reset asynchronizer

reset_sync u_reset_sync(
    .clk(clk),
    .async_reset(async_reset),
    .sync_reset(synced_reset)
);
// instantiate the 2-stage cdc synchronizer
cdc_sync u_cdc_sync(
    .clk(clk),
    .async_in(async_signal),
    .sync_out(synced_signal)

);
endmodule

