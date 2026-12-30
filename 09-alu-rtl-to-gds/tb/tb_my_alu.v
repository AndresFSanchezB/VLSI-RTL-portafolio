`timescale 1ns/1ps

// Self-checking testbench: corner cases and random operands for the eight
// operations, compared with a reference model that does not use the same
// operators as the RTL (bitwise adder, one-bit shifts, shift-and-add multiply).
module tb_my_alu;

    localparam RANDOM_PER_OP = 2000;
    localparam CORNERS       = 6;

    reg         clk = 0;
    reg         reset = 1;
    reg  [15:0] a = 0;
    reg  [15:0] b = 0;
    reg  [2:0]  op = 0;
    wire [15:0] result;

    integer errors = 0;
    integer checks = 0;
    integer i, j, k;
    integer seed = 32'h1234;
    reg [15:0] corner [0:CORNERS-1];

    // expected values, delayed as the two register stages of the ALU
    reg [15:0] exp_d1, exp_d2;
    reg        val_d1 = 0, val_d2 = 0, valid = 0;
    reg [2:0]  op_d1, op_d2;

    my_alu dut (.clk(clk), .reset(reset), .a(a), .b(b), .op(op), .result(result));

    always #5 clk = ~clk;

    function [15:0] add16(input [15:0] x, input [15:0] y, input cin);
        integer n;
        reg c;
    begin
        c = cin;
        for (n = 0; n < 16; n = n + 1) begin
            add16[n] = x[n] ^ y[n] ^ c;
            c = (x[n] & y[n]) | (c & (x[n] ^ y[n]));
        end
    end
    endfunction

    function [15:0] model(input [15:0] x, input [15:0] y, input [2:0] f);
        integer n;
    begin
        model = 16'h0000;
        case (f)
            3'd0: model = add16(x, y, 1'b0);
            3'd1: model = add16(x, ~y, 1'b1);
            3'd2: model = ~(~x | ~y);
            3'd3: model = ~(~x & ~y);
            3'd4: model = (x & ~y) | (~x & y);
            3'd5: begin
                model = x;
                for (n = 0; n < y[3:0]; n = n + 1) model = {model[14:0], 1'b0};
            end
            3'd6: begin
                model = x;
                for (n = 0; n < y[3:0]; n = n + 1) model = {1'b0, model[15:1]};
            end
            3'd7:
                for (n = 0; n < 8; n = n + 1)
                    if (y[n]) model = add16(model, {8'h00, x[7:0]} << n, 1'b0);
        endcase
    end
    endfunction

    always @(posedge clk) begin
        exp_d1 <= model(a, b, op);  exp_d2 <= exp_d1;
        op_d1  <= op;               op_d2  <= op_d1;
        val_d1 <= valid;            val_d2 <= val_d1;
    end

    always @(negedge clk)
        if (val_d2) begin
            checks = checks + 1;
            if (result !== exp_d2) begin
                errors = errors + 1;
                if (errors <= 10)
                    $display("ERROR op %0d: result %h, expected %h (t = %0t)", op_d2, result, exp_d2, $time);
            end
        end

    // inputs change just after the falling edge
    task apply(input [15:0] x, input [15:0] y, input [2:0] f);
    begin
        @(negedge clk);
        #1 a = x; b = y; op = f; valid = 1;
    end
    endtask

    initial begin
        $dumpfile("my_alu.vcd");
        $dumpvars(0, tb_my_alu);

        corner[0] = 16'h0000; corner[1] = 16'h0001; corner[2] = 16'h00FF;
        corner[3] = 16'h7FFF; corner[4] = 16'h8000; corner[5] = 16'hFFFF;

        // synchronous reset clears the output even with active inputs
        a = 16'hFFFF; b = 16'h0001; op = 3'd3;
        repeat (3) @(posedge clk);
        #1 checks = checks + 1;
        if (result !== 16'h0000) begin
            errors = errors + 1;
            $display("ERROR reset: result %h, expected 0000", result);
        end
        @(negedge clk) reset = 0;

        for (k = 0; k < 8; k = k + 1) begin
            for (i = 0; i < CORNERS; i = i + 1)
                for (j = 0; j < CORNERS; j = j + 1)
                    apply(corner[i], corner[j], k[2:0]);
            for (i = 0; i < RANDOM_PER_OP; i = i + 1)
                apply($random(seed), $random(seed), k[2:0]);
        end
        @(negedge clk);
        #1 valid = 0;
        repeat (3) @(negedge clk);

        // expected count: every vector plus the reset check
        if (errors != 0 || checks != 8*(CORNERS*CORNERS + RANDOM_PER_OP) + 1) begin
            $display("FAIL: %0d errors in %0d ALU checks", errors, checks);
            $fatal(1);
        end
        $display("PASS: all %0d ALU checks passed", checks);
        $finish;
    end

endmodule
