`timescale 1ns / 1ps
module sat_mult_4bit_6bit_tb;
	reg  signed [3:0] test_a, test_b;
	wire signed [5:0] out;
	
	sat_mult_4bit_6bit dut (test_a, test_b, out);

	initial begin
		$display("  A   B   |  Output");
		$display("-------------------");
		
		test_a = -8; test_b = -8; #10; $display("%4d %4d | %4d", test_a, test_b, out);
		test_a = -8; test_b =  7; #10; $display("%4d %4d | %4d", test_a, test_b, out);
		test_a =  7; test_b = -8; #10; $display("%4d %4d | %4d", test_a, test_b, out);
		test_a =  7; test_b =  7; #10; $display("%4d %4d | %4d", test_a, test_b, out);
		test_a = -7; test_b = -1; #10; $display("%4d %4d | %4d", test_a, test_b, out);
		test_a =  4; test_b =  4; #10; $display("%4d %4d | %4d", test_a, test_b, out);
		test_a =  5; test_b =  3; #10; $display("%4d %4d | %4d", test_a, test_b, out);
		test_a =  2; test_b = -2; #10; $display("%4d %4d | %4d", test_a, test_b, out);
		test_a = -1; test_b = -9; #10; $display("%4d %4d | %4d", test_a, test_b, out);
		test_a =  1; test_b = -1; #10; $display("%4d %4d | %4d", test_a, test_b, out);
		test_a =  5; test_b = -6; #10; $display("%4d %4d | %4d", test_a, test_b, out);
		test_a = -3; test_b =  6; #10; $display("%4d %4d | %4d", test_a, test_b, out);
		test_a =  0; test_b =  3; #10; $display("%4d %4d | %4d", test_a, test_b, out);
		test_a = -8; test_b =  0; #10; $display("%4d %4d | %4d", test_a, test_b, out);
		test_a =  5; test_b = -8; #10; $display("%4d %4d | %4d", test_a, test_b, out);

		$finish;
	end
endmodule
