`timescale 1ns/1ps

module fixed_to_float_tb;
        
    reg  [6:0] fixed_in;
    wire [3:0] mantissa;
    wire signed [2:0] exponent;

    // Instantiate the design
    fixed_to_float dut (
        .fixed_in (fixed_in),
        .mantissa (mantissa),
        .exponent (exponent)
    );

    // Real variable to store decoded float value
    real decoded_value;
    integer s, e, i;

    // Update decoded_value whenever any input or output changes
    always @(fixed_in or mantissa or exponent) begin
        // 4-bit 2's complement mantissa => s in [-8, +7]
        if (mantissa[3] == 1'b1)
            s = mantissa - 16;
        else
            s = mantissa;

        decoded_value = s / 2.0;

        // exponent is 3-bit 2's complement
        e = exponent;

        // Multiply or divide by 2.0 according to exponent
        if (e > 0) begin
            for (i = 0; i < e; i = i + 1)
                decoded_value = decoded_value * 2.0;
        end
        else if (e < 0) begin
            for (i = 0; i < -e; i = i + 1)
                decoded_value = decoded_value / 2.0;
        end
    end

    // 15 testcases
    initial begin
        $monitor($time, 
            " fixed_in=%b (%4d * 0.25), mantissa=%b, exponent=%d => float=%.3f",
            fixed_in, $signed(fixed_in), mantissa, exponent, decoded_value
        );

        // Test various inputs          True results
        fixed_in = 7'b000_0000; #10;  // +0.0
        fixed_in = 7'b011_1111; #10;  // +15.75
        fixed_in = 7'b100_0000; #10;  // -16.0
        fixed_in = 7'b000_0001; #10;  // +0.25
        fixed_in = 7'b111_1111; #10;  // -0.25
        fixed_in = 7'b000_0100; #10;  // +1.00
        fixed_in = 7'b111_1100; #10;  // -1.00
        fixed_in = 7'b000_1000; #10;  // +2.00
        fixed_in = 7'b001_1111; #10;  // +3.75
        fixed_in = 7'b010_0000; #10;  // +4.00
        fixed_in = 7'b110_1111; #10;  // -4.25
        fixed_in = 7'b011_1100; #10;  // +15.00
        fixed_in = 7'b100_0010; #10;  // -15.50
        fixed_in = 7'b000_0011; #10;  // +0.75
        fixed_in = 7'b111_0110; #10;  // -2.50

        #20 $finish; 
    end

endmodule
