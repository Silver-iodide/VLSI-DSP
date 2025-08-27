`timescale 1ns / 1ps

module adder_5_3_tb();
    reg a, b, c, d, ci;
    wire co, c1, s;
    
    adder_5_3 test_32cases(.a(a), .b(b), .c(c), .d(d), .ci(ci), .co(co), .c1(c1), .s(s));

    integer i; 
    
    initial begin
    $monitor(
    "Time = %t | a=%b b=%b c=%b d=%b ci=%b => co=%b c1=%b s=%b | Correctness: %s",
    $time, a, b, c, d, ci, co, c1, s,
    ((a+b+c+d+ci) == ((co<<1)+(c1<<1)+s)) ? "Y" : "N"
    );
    
    for (i = 0; i < 32; i=i+1) begin
        {a,b,c,d,ci} = i; 
        #10;
        end 
    
    #10
    $finish; 
    end
    
endmodule
