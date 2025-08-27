`timescale 1ns / 1ps
module sat_mult_4bit_6bit (x, y, z);
	input  signed [3:0] x, y;
	output reg signed [5:0] z;
	
	wire signed [7:0] temp_f;
        	
	assign temp_f = x * y;  // 4-bit x 4-bit => 8-bit signed
	
	always @* begin
		if (temp_f > 31)
			z = 6'd31;       // +31 is 011111 in 6-bit
		else if (temp_f < -32)
			z = -32;         // -32 is 100000 in 6-bit
		else
			z = temp_f[5:0]; // normal case
	end
endmodule
