`timescale 1ns/1ps

module float_to_fixed_tb();

    reg  signed [3:0] mantissa;   
    reg  signed [2:0] exponent;   
    wire signed [10:0] out;       
    
float_to_fixed uut (
    .mantissa(mantissa),
    .exponent(exponent),
    .out(out)
);

// Convert the input into a real number
function real float_value(
    input signed [3:0] man_3_1, 
    input signed [2:0] exp_2s
);
    integer man_int, exp_int;
    real mant_real, power;
    begin
    man_int = man_3_1; // sign-extend from 4 bits to 32 bits
    exp_int = exp_2s;

    // 3.1 format => man_int / 2.0
    mant_real = man_int / 2.0;

    // exponent => multiply by 2^(exp)
    if (exp_int >= 0)
      power = 1.0 * (1 << exp_int);
    else
      power = 1.0 / (1 << -exp_int);

    float_value = mant_real * power;
    end
endfunction


// Convert 11-bit 2's complement output into a real number
function real fixed_value(
    input signed [10:0] val_6_5
);
    integer tmp;
    begin
    tmp = val_6_5; // sign-extend from 11 bits to 32 bits
    fixed_value = tmp / 32.0;
    end
endfunction


// A task to print input, output, and a (Y/N) indicating correctness
task print_conversion;
    real in_float, out_float;
    reg [31:0] cert;
    begin
    in_float  = float_value(mantissa, exponent);
    out_float = fixed_value(out);

    // if the difference is pretty small, mark "Y," otherwise "N"
    // in case floating point might might bring about some tiny errors
    if ((out_float - in_float) < 1e-10 && (out_float - in_float) > -1e-10)
        cert = "Y";
    else
        cert = "N";

    $display("%4dns | inMan=%b(%d), inExp=%b(%d) => FloatIn=%7.5f || out=%b(%d), FixedOut=%7.5f | Cert=%s", 
    $time, mantissa, mantissa, exponent, exponent, in_float,
    out, out, out_float, cert
    );
    end
endtask

// 15 test cases and print results
  
initial begin
    // 1) Largest negative: mantissa = -4 (1000 => -8/2 = -4), exponent = 3(011 => +3) => -32
    mantissa=4'b1000; exponent=3'b011; #10; print_conversion();
    
    // 2) Largest positive: mantissa = +3.5 (0111 => 7/2=3.5), exponent=3 (011 => +3) => 28
    mantissa=4'b0111; exponent=3'b011; #10; print_conversion();

    // 3) Smallest positive: mantissa = +0.5 (0001 => 1/2=0.5), exponent=-4 (100 => -4) => 0.03125
    mantissa=4'b0001; exponent=3'b100; #10; print_conversion();

    // 4) mantissa=0 => output = 0 regardless of exponent
    mantissa=4'b0000; exponent=3'b011; #10; print_conversion();

    // 5) mantissa=+1.0 (0010 => 2/2=1.0), exponent=0 (000 => *1) => 1.0
    mantissa=4'b0010; exponent=3'b000; #10; print_conversion();

    // 6) mantissa=+1.5 (0011 => 3/2=1.5), exponent=+2 (010 => *4) => 6.0
    mantissa=4'b0011; exponent=3'b010; #10; print_conversion();

    // 7) mantissa=-0.5 (1111 => -1/2=-0.5), exponent=0 => -0.5
    mantissa=4'b1111; exponent=3'b000; #10; print_conversion();

    // 8) mantissa=-3.5 (1001 => -7/2=-3.5), exponent=+3 => -28
    mantissa=4'b1001; exponent=3'b011; #10; print_conversion();

    // 9) mantissa=+3.5 (0111), exponent=-4 => 3.5 * 1/16 => 0.21875
    mantissa=4'b0111; exponent=3'b100; #10; print_conversion();

    // 10) mantissa=-3 (1010 => -6/2=-3), exponent=+2 => -12
    mantissa=4'b1010; exponent=3'b010; #10; print_conversion();

    // 11) mantissa=+2 (0100 => 4/2=2), exponent=-3 (101 => /8) => 0.25
    mantissa=4'b0100; exponent=3'b101; #10; print_conversion();

    // 12) mantissa=-4 (1100 => -4/2=-2), exponent=+2 => -8
    mantissa=4'b1100; exponent=3'b010; #10; print_conversion();

    // 13) mantissa=-2 (1110 => -2/2=-1), exponent=+1 => -2
    mantissa=4'b1110; exponent=3'b001; #10; print_conversion();

    // 14) mantissa=+1 (0010 => 2/2=1), exponent=-3 (101 => /8) => 0.125
    mantissa=4'b0010; exponent=3'b101; #10; print_conversion();

    // 15) mantissa=-1.5 (1101 => -3/2=-1.5), exponent=-4 => -1.5*(1/16)= -0.09375
    mantissa=4'b1101; exponent=3'b100; #10; print_conversion();

    #20 $stop;
end

endmodule
