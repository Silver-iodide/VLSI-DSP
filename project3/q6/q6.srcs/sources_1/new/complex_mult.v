module complex_mult (
    input  clk,
    input  signed [3:0] a_r,
    input  signed [3:0] a_i,
    input  signed [3:0] b_r,
    input  signed [3:0] b_i,
    output reg signed [8:0] p_r,
    output reg signed [8:0] p_i
);

    // Stage 1: Latch Inputs
    reg signed [3:0] reg_ar, reg_ai;
    reg signed [3:0] reg_br, reg_bi;

    always @(posedge clk) begin
        reg_ar <= a_r;
        reg_ai <= a_i;
        reg_br <= b_r;
        reg_bi <= b_i;
    end

    // Stage 2: Compute Outputs
    always @(posedge clk) begin
        p_r <= (reg_ar * reg_br) - (reg_ai * reg_bi);
        p_i <= (reg_ar * reg_bi) + (reg_ai * reg_br);
    end

endmodule
