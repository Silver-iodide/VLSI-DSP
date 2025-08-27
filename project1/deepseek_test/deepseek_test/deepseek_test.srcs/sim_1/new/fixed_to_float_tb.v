`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 01/27/2025 10:46:43 AM
// Design Name: 
// Module Name: fixed_to_float_tb
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module tb_fixed_to_float;
    reg [6:0] fixed;
    wire [3:0] mantissa;
    wire [2:0] exponent;

    fixed_to_float uut (.fixed(fixed), .mantissa(mantissa), .exponent(exponent));

    initial begin
        // Test cases covering extremes and critical values
        fixed = 7'b1000000; #10; // -16.00
        fixed = 7'b0111111; #10; // +15.75
        fixed = 7'b0000001; #10; // +0.25
        fixed = 7'b1111111; #10; // -0.25
        fixed = 7'b0000000; #10; // 0.00
        fixed = 7'b0010000; #10; // +2.00
        fixed = 7'b1101111; #10; // -2.25
        fixed = 7'b0100000; #10; // +4.00
        fixed = 7'b1001000; #10; // -7.00
        fixed = 7'b0011000; #10; // +3.00
        fixed = 7'b1010000; #10; // -8.00
        fixed = 7'b0110000; #10; // +6.00
        fixed = 7'b1110000; #10; // -0.50
        fixed = 7'b0001000; #10; // +0.50
        fixed = 7'b0111100; #10; // +15.00
        $finish;
    end
endmodule
