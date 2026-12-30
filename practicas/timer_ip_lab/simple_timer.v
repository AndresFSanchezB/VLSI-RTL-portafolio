`timescale 1ns/1ps

module simple_timer
#(
    WIDTH = 8 //width of timer counter 
)(
    input wire clk,   //system clock
    input wire rst,   // synchronous reset
    input wire start, //start the timer
    input wire [WIDTH-1:0] load_val, //initial countdown value

    output reg done       // high when timer reaches zero

);

reg [WIDTH-1:0] count; //this is the internal time counter register
reg running; // indicates timer is active

always @(posedge clk or posedge rst) begin
    if(rst) begin
        count <= 0;
        running <= 0;
        done <= 0;
    end
    else begin
        if(start) begin
            //load the preset value and start countung
            count <= load_val;
            running <= 1;
            done <= 0;
        end
        else if(running) begin
            if(count > 0) begin
                count = count -1; //decerement counter (this is when the timer really start the count)
            end
            else begin
                running <= 0; // stop timer
                done <= 1;    // raise done flag signal
            end

        end
    end
end
endmodule
