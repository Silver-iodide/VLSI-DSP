module full_adder(
    input wire a, b, c, 
    output wire co, s
    );
    
    assign s = a ^ b ^c;
    assign co = (a&b) | (a&c) | (b&c); 
endmodule
