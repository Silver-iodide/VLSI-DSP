`timescale 1ns / 1ps
module rounding_mul_4bit_tb;
	reg signed [3:0] P, R;	
	wire signed [3:0] out_V;		
	
	rounding_mul_4bit uut ( P, R, out_V );
	
	initial begin
		$display(" P R | out_V ");
		$display("---------------------");
		
		P = -8; R = -8; #10; $display("%4d %4d | %4d", P, R, out_V);
		P = -8; R =  7; #10; $display("%4d %4d | %4d", P, R, out_V);
		P =  7; R = -8; #10; $display("%4d %4d | %4d", P, R, out_V);
		P =  7; R =  7; #10; $display("%4d %4d | %4d", P, R, out_V);
		P = -8; R = -1; #10; $display("%4d %4d | %4d", P, R, out_V);
		P =  4; R =  4; #10; $display("%4d %4d | %4d", P, R, out_V);
		P =  3; R =  3; #10; $display("%4d %4d | %4d", P, R, out_V);
		P =  2; R = -2; #10; $display("%4d %4d | %4d", P, R, out_V);
		P = -1; R = -1; #10; $display("%4d %4d | %4d", P, R, out_V);
		P =  1; R = -1; #10; $display("%4d %4d | %4d", P, R, out_V);
		P =  5; R = -6; #10; $display("%4d %4d | %4d", P, R, out_V);
		P = -3; R =  6; #10; $display("%4d %4d | %4d", P, R, out_V);
		P =  0; R =  7; #10; $display("%4d %4d | %4d", P, R, out_V);
		P = -8; R =  0; #10; $display("%4d %4d | %4d", P, R, out_V);
		P =  5; R = -8; #10; $display("%4d %4d | %4d", P, R, out_V);
		
		$finish;
	end
endmodule
