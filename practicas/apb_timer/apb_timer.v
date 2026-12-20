//APB-based countdown timer
//Register map:
//0x00 -> Load register
//0x04 -> Control register (bit[0] : start/stop)
//0x08 -> Status register  (bit[0] : timer_done)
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

//APB write path
//Valid write: psel = 1, penable = 1, pwrite = 1
always @(posedge pclk or negedge presetn) begin
    if(!presetn) begin
        load_val <= 0;
        running <= 0;
    end
    else if(psel && penable && pwrite) begin
        case (paddr)
            8'h00: load_val <= pwdata[WIDTH-1:0];
            8'h04: running <= pwdata[0];
        endcase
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

//timer logic
//counter decerements while running
//on reaching zero, timer_done is asserted
always @(posedge pclk or negedge presetn) begin
    if(!presetn) begin
        count      <= 0;
        timer_done <= 0;
    end
    else if(running) begin
        if(count == 0)begin
            count <= load_val;
            timer_done <= 1;
            running <= 0;
        end
        else begin
            count <= count-1;
            timer_done <= 0;
        end
    end
end
endmodule