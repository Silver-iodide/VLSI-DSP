// This module contains six 3:2 carry save adder, each has three inputs and 2 outputs. 
// the inputs are a, b, c which are converted to 6 bit 2's complement number
// Outputs are partial sum and carry, which will be added to generate the final result. 
module CSA_3_2
#(
    parameter WIDTH = 6
)
(
    input  [WIDTH-1:0] x,
    input  [WIDTH-1:0] y,
    input  [WIDTH-1:0] z,
    output [WIDTH-1:0] ps, // partial sum
    output [WIDTH-1:0] pc  // partial carry
    );
    genvar i;
    generate
        for(i=0; i<WIDTH; i=i+1) begin : bitwise_csa
            // Full adder:
            assign ps[i] = x[i] ^ y[i] ^ z[i];
            assign pc[i] = (x[i] & y[i]) | (y[i] & z[i]) | (z[i] & x[i]);
        end
    endgenerate
endmodule
