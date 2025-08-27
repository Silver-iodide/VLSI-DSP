module float_to_fixed (
    input  wire signed [3:0] mantissa, 
    input  wire signed [2:0] exponent, 
    output reg  signed [10:0] out     
);
  // registers for bit extension 
  reg  signed [7:0]  mantissa_ext;
  reg  signed [15:0] shifted_val;
  integer temp;

  always @* begin
    // sign extend the mantissa from 4 bit to 8 bit
    mantissa_ext = {{4{mantissa[3]}}, mantissa}; 

    // left shift according to exponent+4 
    shifted_val = mantissa_ext <<< (exponent + 4);

    // shifted_val is the 16-bit 2's complement numeber with range[-1024,1023]
    // we have to convert them into 11-bit 2's complement
    temp = shifted_val;

    if (temp < 0) begin
      temp = temp + 2048;
    end

    // truncate into 11-bit, 6.5 format
    out = temp[10:0];
  end

endmodule
