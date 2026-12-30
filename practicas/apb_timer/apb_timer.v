//APB-based countdown timer
//Register map:
//0x00 -> Load register    (R/W)
//0x04 -> Control register (R/W, bit[0] : start/stop)
//0x08 -> Status register  (R,   bit[0] : timer_done)
//
//Writing 1 to the control register loads the counter with the load register
//and clears timer_done. The counter then decrements once per clock; when it
//reaches zero, timer_done is set (and stays set until the next start) and the
//timer stops. Writing 0 to the control register stops the timer.
`timescale 1ns/1ps


module apb_timer
#(
    parameter WIDTH = 8  // counter width
)(
    //apb interface
    input wire pclk,          //apb clock
    input wire presetn,       //active-low reset
    input wire psel,          //peripheral select
    input wire penable,       //access phase indicator
    input wire pwrite,        //1= write, 0 = read
    input wire [7:0] paddr,   //register address
    input wire [31:0] pwdata, // write data
    output reg [31:0] prdata, //read data

    //timer status output
    output reg timer_done
);

//internal timer registers
reg [WIDTH -1:0] load_val;   //programmed timer value
reg [WIDTH -1:0] count;      //active counter
reg              running;    //timer enable

//valid write: psel = 1, penable = 1, pwrite = 1
wire apb_wr = psel && penable && pwrite;

//load register
always @(posedge pclk or negedge presetn) begin
    if(!presetn)
        load_val <= 0;
    else if(apb_wr && paddr == 8'h00)
        load_val <= pwdata[WIDTH-1:0];
end

//control register and counter
//running, count and timer_done are driven only from this block
always @(posedge pclk or negedge presetn) begin
    if(!presetn) begin
        running    <= 0;
        count      <= 0;
        timer_done <= 0;
    end
    else if(apb_wr && paddr == 8'h04) begin
        running <= pwdata[0];
        if(pwdata[0]) begin
            count      <= load_val;   //start: load the programmed value
            timer_done <= 0;          //and clear the previous done flag
        end
    end
    else if(running) begin
        if(count == 0) begin
            timer_done <= 1;
            running    <= 0;
        end
        else begin
            count <= count - 1;
        end
    end
end

//APB read path
//Valid read: psel = 1, pwrite = 0
always @(*) begin
    prdata = 32'h0;

    if(psel && !pwrite) begin
        case(paddr)
            8'h00: prdata = {{(32-WIDTH){1'b0}}, load_val};
            8'h04: prdata = {31'b0, running};
            8'h08: prdata = {31'b0, timer_done};
            default: prdata = 32'h0;
        endcase
    end
end

endmodule
