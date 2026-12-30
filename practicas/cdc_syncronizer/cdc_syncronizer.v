module cdc_syncronizer(
    input clk,
    input async_in,
    output reg synced //syncronized output signal
);

reg stage1; // First-stage flip-flop

//Here is the 2 stage flip flop chain for synchronization

always @(posedge clk) begin
    stage1 <= async_in;
    synced <= stage1;
end
endmodule