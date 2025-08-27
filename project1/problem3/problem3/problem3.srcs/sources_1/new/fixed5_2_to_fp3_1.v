module fixed_to_float (
    input  wire [6:0] fixed_in,       // 7-bit 5.2 2's complement
    output reg  [3:0] mantissa,       // 4-bit (3.1) 2's complement mantissa
    output wire signed [2:0] exponent // 3-bit two's complement exponent
);
    
    // Internal signals
    reg [3:0] mantissa_pos;
    wire sign_in = fixed_in[6];

    // Extend input to 9 bits to save sign during shifting
    wire [8:0] extended_in = {{2{sign_in}}, fixed_in};

    // Check zero 
    wire is_zero = (fixed_in == 7'd0);

    // Absolute value storage
    reg [8:0] abs;

    // Exponent is stored in a 3-bit register, then combined as 2's complement
    reg [2:0] exponent_reg;
    assign exponent = {exponent_reg[2], exponent_reg};

    // Temporary integer for exponent arithmetic
    integer temp_exp;
            
    // Main combinational block
    always @* begin
        if (is_zero) begin
            // edge case: If input is 0, output is 0
            mantissa     = 4'b0000;
            exponent_reg = 3'd0;
        end
        else begin
            // Compute absolute value
            if (extended_in[8] == 1'b1)
                abs = ~extended_in + 9'd1;
            else
                abs = extended_in;

            // Initialize exponent to 0
            exponent_reg = 3'd0;

            // Normalize absolute value to [8, 15], corresponding to [2.0, 4.0]
            // right shift if abs >= 16 => exponent++
            // left shift  if abs < 8   => exponent--
            // Keep exponent in [-4, 3]

            // Right shift
            while (abs >= 9'd16 && $signed({exponent_reg[2], exponent_reg}) < 3) begin
                abs   = abs >> 1;
                temp_exp  = $signed({exponent_reg[2], exponent_reg});
                temp_exp  = temp_exp + 1;
                exponent_reg = temp_exp[2:0];
            end

            // Left shift
            while (abs < 9'd8 && $signed({exponent_reg[2], exponent_reg}) > -4) begin
                abs   = abs << 1;
                temp_exp  = $signed({exponent_reg[2], exponent_reg});
                temp_exp  = temp_exp - 1;
                exponent_reg = temp_exp[2:0];
            end

            // D) Convert abs to 3.1 format (4 bits)
            //    abs[3:2] = integer part, abs[1] = fractional bit
            mantissa_pos = {1'b0, abs[3:2], abs[1]};

            // If original input was negative, take 2's complement of mantissa_pos
            if (extended_in[8] == 1'b1)
                mantissa = ~mantissa_pos + 4'b0001;
            else
                mantissa = mantissa_pos;
        end
    end

endmodule
