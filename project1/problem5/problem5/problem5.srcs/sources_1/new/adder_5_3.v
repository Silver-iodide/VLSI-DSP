module adder_5_3(
    input a, b, c, d, ci,
    output co, c1, s
);
    wire sum1, carry1, carry2;
    
    // First FA for (a,b,c)
    full_adder adder1(
      .a(a), .b(b), .c(c),
      .co(carry1),
      .s(sum1)
    );
    
    // Second FA for (sum1,d,ci)
    full_adder adder2(
      .a(sum1), .b(d), .c(ci),
      .co(carry2),
      .s(s)
    );
    
    assign c1 = carry1 | carry2;  // middle carry bit
    assign co = carry1 & carry2;  // highest carry bit

endmodule