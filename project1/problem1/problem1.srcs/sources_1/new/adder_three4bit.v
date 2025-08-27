module adder_three4bit(
    input  [3:0] a,  // unsigned 2.2
    input  [3:0] b,  // sign-magnitude, 3.1
    input  [3:0] c,  // 2's complement, 3.1
    output [6:0] sum // 2's complement, 5.2
);

// Convert the a, b, c inputs into 6-bit 2's complement number first

// For a, add two '0's

    wire [5:0] A;
    assign A = {2'b00, a};
    
// For b, separate the sign bit and the magnitude first;
    wire b_sign = b[3];
    wire [2:0] b_mag = b[2:0];
    wire [3:0] b_mag_shift = { b_mag, 1'b0 }; // left shift: same resolution
    wire [5:0] b_tmp = {2'b00, b_mag_shift};
    wire [5:0] B     = b_sign ? (~b_tmp + 1'b1) : b_tmp;
    
// For c, sign extended to 6-bit
    wire [5:0] C = {c[3], c[3], c[2], c[1], c[0], 1'b0};
    

// After the conversion, plug in these three numbers into the CSA and get two outputs
    wire [5:0] ps, pc;
    CSA_3_2 two_6bit_output (
        .x(A),
        .y(B),
        .z(C),
        .ps(ps),
        .pc(pc)
    );

// Add ps and pc together to get final result
    // wire [6:0] summation = {1'b0, ps} + (pc << 1);
    wire [6:0] ext_ps = { ps[5], ps };     
    wire [6:0] ext_pc = { 1'b0, pc };       
    wire [6:0] summation = ext_ps + (ext_pc << 1);

    assign sum = summation;
endmodule