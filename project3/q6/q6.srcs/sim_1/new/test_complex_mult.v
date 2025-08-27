`timescale 1ns / 1ps
module test_complex_mult;

    reg clk;
    reg signed [3:0] in_ar, in_ai, in_br, in_bi;
    wire signed [8:0] out_pr, out_pi;

    integer i, j, k, l;
    integer errors, ok_count, failing_count;
    reg signed [8:0] ref_r, ref_i;

    // Generate clock: toggles every 5 ns
    always #5 clk = ~clk;

    complex_mult uut (
        .clk(clk),
        .a_r(in_ar),
        .a_i(in_ai),
        .b_r(in_br),
        .b_i(in_bi),
        .p_r(out_pr),
        .p_i(out_pi)
    );

    initial begin
        clk = 0;
        errors = 0;
        ok_count = 0;
        failing_count = 0;

        //   We feed 0,0,0,0 for two clock cycles so that
        //   Stage 1 and Stage 2 have valid known data
        //   before we start the real tests.
        in_ar = 0;
        in_ai = 0;
        in_br = 0;
        in_bi = 0;

        @(posedge clk);  // 1st flush cycle
        @(posedge clk);  // 2nd flush cycle


        for (i = -8; i <= 7; i = i + 1) begin
            for (j = -8; j <= 7; j = j + 1) begin
                for (k = -8; k <= 7; k = k + 1) begin
                    for (l = -8; l <= 7; l = l + 1) begin

                        // Present new inputs
                        in_ar = i;
                        in_ai = j;
                        in_br = k;
                        in_bi = l;

                        // Golden reference
                        ref_r = (i * k) - (j * l);
                        ref_i = (i * l) + (j * k);
                        
                        // Make the first 11 cases wrong
                        if (failing_count <= 10) begin
                            ref_r = ref_r + 1;
                            failing_count = failing_count +1; 
                        end
                      
                        
                        // Wait two clock edges for the two-stage pipeline
                        @(posedge clk);
                        @(posedge clk);

                        // Compare
                        if ((out_pr !== ref_r) || (out_pi !== ref_i)) begin
                            $display("input=%0d,%0d,%0d,%0d out_hw=%0d,%0d out_ref=%0d,%0d Error!",
                                     i, j, k, l, out_pr, out_pi, ref_r, ref_i);
                            errors = errors + 1;
                        end 
                        else begin
                            if (ok_count <= 100) begin
                        
                            $display("input=%0d,%0d,%0d,%0d out_hw=%0d,%0d out_ref=%0d,%0d ok",
                                     i, j, k, l, out_pr, out_pi, ref_r, ref_i);
                                     ok_count = ok_count + 1;
                        end
                        end
                    end
                end
            end
        end

        $display("Total errors: %0d", errors);
        $stop;
    end

endmodule
