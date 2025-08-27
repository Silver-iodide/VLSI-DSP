`timescale 1ns/1ps

module three_input_adder_tb();

reg  [3:0] a, b, c;
wire [6:0] sum;

// Instantiate the top-level module
adder_three4bit dut(
    .a(a),
    .b(b),
    .c(c),
    .sum(sum)
);

// A function to decode the inputs and output from their fixed-point representation
// into floating-point values, and then print them.
task decode_and_print;
    real a_val, b_val, c_val, sum_val;
begin
    // 'a' is unsigned 2.2 => the real value is (a / 4.0)
    a_val = a / 4.0;

    // 'b' is sign-magnitude 2.1 => b[3] is the sign bit; b[2:1] is the integer portion;
    // b[0] is the fractional bit (0.5). If sign=1, we negate the magnitude.
    b_val = (b[3] ? -1.0 : 1.0) * ( (b[2:1]) + (b[0] ? 0.5 : 0.0) );

    // 'c' is a 4-bit 2's complement number in 3.1 format => interpreted as a signed
    // integer times 0.5.
    c_val = $signed(c) * 0.5;

    // 'sum' is a 7-bit 2's complement number with 2 fractional bits => (sum / 4.0)
    sum_val = $signed(sum) / 4.0;

    // Print out the results
    $display("time=%6t ns,  a=%b=%.2f, b=%b=%.2f, c=%b=%.2f => sum=%b=%.2f",
    $time,
    a, a_val,
    b, b_val,
    c, c_val,
    sum, sum_val
    );
end
endtask

// 15 testcases
initial begin
    
    // 1) a=0.00, b=-3.50, c=-4.00 => sum=-7.50
    a = 4'b0000;  
    b = 4'b1111;  
    c = 4'b1000;  
    #5; decode_and_print; #5;

    // 2) a=3.75, b=3.50, c=3.50 => sum=10.75
    a = 4'b1111;  
    b = 4'b0111;  
    c = 4'b0111;
    #5; decode_and_print; #5;

    // 3) a=0.25, b=0.00, c=0.00 => sum=0.25
    a = 4'b0001;  
    b = 4'b0000;  
    c = 4'b0000;
    #5; decode_and_print; #5;

    // 4) a=1.50, b=-2.50, c=1.00 => sum=0.00
    a = 4'b0110;  
    b = 4'b1101;  
    c = 4'b0010;
    #5; decode_and_print; #5;

    // 5) a=2.75, b=3.00, c=-2.50 => sum=3.25
    a = 4'b1011;  
    b = 4'b0110;  
    c = 4'b1011;
    #5; decode_and_print; #5;

    // 6) a=0.00, b=0.00, c=0.00 => sum=0.00
    a = 4'b0000;  
    b = 4'b0000;  
    c = 4'b0000;
    #5; decode_and_print; #5;

    // 7) a=2.00, b=-1.00, c=3.00 => sum=4.00
    a = 4'b1000;  
    b = 4'b1001;  
    c = 4'b0110;
    #5; decode_and_print; #5;

    // 8) a=2.25, b=-2.00, c=2.50 => sum=2.75
    a = 4'b1001;  
    b = 4'b1010;  
    c = 4'b0101;
    #5; decode_and_print; #5;

    // 9) a=2.50, b=1.50, c=2.00 => sum=6.00
    a = 4'b1010;  
    b = 4'b0011;  
    c = 4'b0100;
    #5; decode_and_print; #5;

    // 10) a=3.00, b=0.50, c=-1.00 => sum=2.50
    a = 4'b1100;  
    b = 4'b0001;  
    c = 4'b1110;
    #5; decode_and_print; #5;

    // 11) a=3.25, b=4.00, c=-2.00 => sum=5.25
    a = 4'b1101;  
    b = 4'b0100;  
    c = 4'b1100;
    #5; decode_and_print; #5;

    // 12) a=0.75, b=2.00, c=1.50 => sum=4.25
    a = 4'b0011;  
    b = 4'b0010;  
    c = 4'b0011;
    #5; decode_and_print; #5;

    // 13) a=1.00, b=-6.00, c=3.00 => sum=-2.00
    a = 4'b0100;  
    b = 4'b1110;  
    c = 4'b0110;
    #5; decode_and_print; #5;

    // 14) a=1.25, b=2.50, c=0.50 => sum=4.25
    a = 4'b0101;  
    b = 4'b0101;  
    c = 4'b0001;
    #5; decode_and_print; #5;

    // 15) a=2.25, b=-0.00, c=-3.50 => sum=-1.25
    a = 4'b1001;  
    b = 4'b1000;  
    c = 4'b1001;
    #5; decode_and_print; #5;

    #20 $finish;
end

endmodule
