`timescale 1ns/1ps
module tan_testbench;
	reg clk;
	reg [11:0] theta;
	wire [15:0] out_full;
	
	integer fd, i;
	
	// Instantiate Full LUT design
	tan_design1 fullLUT (.clk(clk), .theta(theta), .out(out_full));
	
	initial begin
		clk = 0;
		theta = 0;
		
		fd = $fopen("tan_output.m", "w");
		
		#10; // small delay
		
		for (i = 0; i < 4096; i = i + 1) begin
			theta = i[11:0];
			
			#10;
			$fwrite(fd, "%d %d\n", i, out_full);
			// Wait a bit more before next iteration
			#10;
		end
		
		$fclose(fd);
		#50;
		$stop;
	end
	
	always #5 clk = ~clk;
endmodule
