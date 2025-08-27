`timescale 1ns/1ps
module tan_testbench_interp;
	reg clk;
	reg start;
	reg [11:0] theta;
	wire [15:0] out;
	wire valid;

	integer fd, i;

	tan_design2 dut (
		.clk(clk),
		.start(start),
		.theta(theta),
		.out(out),
		.valid(valid)
	);

	initial begin
		clk = 0;
		start = 0;
		theta = 0;

		fd = $fopen("tan_output_interp.m", "w");

		#20; 
		for (i = 0; i < 4096; i = i + 1) begin
			theta = i[11:0];
			start = 1;
			#10;
			start = 0;
			#10; 
			$fwrite(fd, "%d %d\n", i, out);
			#10;
		end

		$fclose(fd);
		#50;
		$stop;
	end

	always #5 clk = ~clk;
endmodule
