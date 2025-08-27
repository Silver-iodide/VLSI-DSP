`timescale 1ns / 1ps
module rounding_mul_4bit (
	input signed [3:0] A, B,	
	output reg signed [3:0] res_Q		
);

	wire signed [7:0] mid_P;		// 8-bit intermediate product
	
	assign mid_P = A * B;
	
	always @* begin
		if(mid_P >= 0)
			res_Q = (mid_P + 8) >>> 4;	// add 1/2 LSB for positive values and shift right 4 bits
		else
			res_Q = -(( -mid_P + 8) >>> 4);	// handle negatives by taking absolute, adding bias, shifting, then restoring sign
	end
endmodule

