`timescale 1ns/1ps

module apb_timer_tb;

    //apb interface
    reg pclk;
    reg presetn = 0;
    reg psel = 0;
    reg penable = 0;
    reg pwrite = 0;
    reg [7:0] paddr = 0;
    reg [31:0] pwdata = 0;
    wire [31:0] prdata;
    wire        timer_done;

    //dut instance

    apb_timer dut(
        .pclk(pclk),
        .presetn(presetn),
        .psel(psel),
        .penable(penable),
        .pwrite(pwrite),
        .paddr(paddr),
        .pwdata(pwdata),
        .prdata(prdata),
        .timer_done(timer_done)
    );

    //clock generation
    always #5 pclk = ~pclk;

    //monitor timer completion
    always @(posedge timer_done)
        $display("Timer = %0t  :  Timer Done", $time);

    //apb write task
    task apb_write(input [7:0] addrs, input [31:0] data);
    begin
        @(posedge pclk);
            psel = 1; 
            pwrite =1;
            penable = 0;
            paddr = addrs;
            pwdata = data;
            @(posedge pclk);
            penable = 1;
            @(posedge pclk);
            psel = 0;
            penable = 0;
            pwrite = 0;
    end
    endtask
    
    //APB read task
    task apb_read(input [7:0] addrs);
    begin
        @(posedge pclk);
        psel =1;
        pwrite = 0;
        penable = 0;
        paddr = addrs;
        @(posedge pclk);
        penable = 1;
        @(posedge pclk);
        $display("Read [0x%0h] = %0d", addrs, prdata);
        psel = 0;
        penable = 0;

    end
    endtask

    //test secuence 
    initial begin
        $dumpfile("apb_timer.vcd");
        $dumpvars(0, apb_timer_tb);


        //appply reset

        #10 presetn = 1;

        //program load value = 5
        apb_write(8'h00,5);

        //start timer

        apb_write(8'h04, 1);

        //wait and read status
        #80 apb_read(8'h08);

        //program lod value = 3
        apb_write(8'h00, 3);

        //start timer again
        apb_write(8'h04,1);

        //read status delay
        #50 apb_read(8'h08);

        #50 $finish;
    end
endmodule