module fixed_to_float (
    input wire [6:0] fixed,
    output reg [3:0] mantissa,
    output reg [2:0] exponent
);

reg [6:0] abs_value;
wire sign = fixed[6];
integer i;

always @(*) begin
    // Compute absolute value
    if (sign)
        abs_value = ~fixed + 1'b1;
    else
        abs_value = fixed;

    // Find the highest set bit
    for (i = 6; i >= 0; i = i - 1) begin
        if (abs_value[i]) begin
            exponent = i - 2; // Adjust for 5.2 format
            break;
        end
    end

    // Shift and truncate mantissa
    if (i < 0) begin // Zero case
        mantissa = 4'b0000;
        exponent = 3'b000;
    end else begin
        reg [6:0] shifted = abs_value << (6 - i);
        mantissa = {sign, shifted[5:3]}; // Truncate to 3.1 format
    end
end

endmodule