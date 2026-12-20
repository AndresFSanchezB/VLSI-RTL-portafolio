module my_alu (
    input  wire        clk,
    input  wire        reset,

    input  wire [15:0] a,
    input  wire [15:0] b,
    input  wire [2:0]  op,

    output reg  [15:0] result
);

    // ------------------------------------------------------------
    // Input registers
    // ------------------------------------------------------------

    reg [15:0] a_reg;
    reg [15:0] b_reg;
    reg [2:0]  op_reg;

    always @(posedge clk) begin
        if (reset) begin
            a_reg  <= 16'b0;
            b_reg  <= 16'b0;
            op_reg <= 3'b000;
        end
        else begin
            a_reg  <= a;
            b_reg  <= b;
            op_reg <= op;
        end
    end


    // ------------------------------------------------------------
    // Combinational ALU
    //
    // op = 000 : Addition
    // op = 001 : Subtraction
    // op = 010 : AND
    // op = 011 : OR
    // op = 100 : XOR
    // op = 101 : Shift left
    // op = 110 : Shift right
    // op = 111 : 8-bit multiplication
    // ------------------------------------------------------------

    reg [15:0] result_comb;

    always @(*) begin

        case (op_reg)

            3'b000: begin
                result_comb = a_reg + b_reg;
            end

            3'b001: begin
                result_comb = a_reg - b_reg;
            end

            3'b010: begin
                result_comb = a_reg & b_reg;
            end

            3'b011: begin
                result_comb = a_reg | b_reg;
            end

            3'b100: begin
                result_comb = a_reg ^ b_reg;
            end

            3'b101: begin
                // Shift a_reg left by the lower 4 bits of b_reg
                result_comb = a_reg << b_reg[3:0];
            end

            3'b110: begin
                // Shift a_reg right by the lower 4 bits of b_reg
                result_comb = a_reg >> b_reg[3:0];
            end

            3'b111: begin
                // 8-bit x 8-bit multiplication gives a 16-bit result
                result_comb = a_reg[7:0] * b_reg[7:0];
            end

            default: begin
                result_comb = 16'b0;
            end

        endcase

    end


    // ------------------------------------------------------------
    // Output register
    // ------------------------------------------------------------

    always @(posedge clk) begin
        if (reset) begin
            result <= 16'b0;
        end
        else begin
            result <= result_comb;
        end
    end

endmodule