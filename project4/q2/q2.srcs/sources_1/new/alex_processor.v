module alex_processor(
    input wire clk,
    input wire rst_n,
    input wire go,
    output reg done,
    
    output reg [10:0] pixel_addr,
    output reg pixel_rd_en,
    input wire [7:0] pixel_data,
    
    output reg [6:0] filter_addr,
    output reg filter_rd_en,
    input wire [7:0] filter_data,
    
    output reg [15:0] output_data,
    output reg output_valid
);

    // Parameters
    parameter IMG_SIZE = 35;
    parameter FILTER_SIZE = 11;
    parameter STRIDE = 4;
    parameter POOL_S = 2;
    parameter POOL_Z = 3;
    
    // Calculated parameters
    parameter CONV_OUT_SIZE = (IMG_SIZE - FILTER_SIZE)/STRIDE + 1; // 7
    parameter POOL_OUT_SIZE = (CONV_OUT_SIZE - POOL_Z)/POOL_S + 1; // 3 (corrected formula)
    
    // FSM states
    localparam IDLE = 4'd0;
    localparam LOAD_WINDOW = 4'd1;
    localparam CONV = 4'd2;
    localparam RELU = 4'd3;
    localparam POOL = 4'd4;
    localparam PREPARE_OUTPUT = 4'd5;
    localparam OUTPUT_RESULTS = 4'd6;
    localparam DONE_STATE = 4'd7;
    
    reg [3:0] state, next_state;
    
    // Control registers
    reg [5:0] conv_x, conv_y;     // Current convolution window position (0-34)
    reg [3:0] window_x, window_y; // Position within current window (0-10)
    reg [2:0] pool_x, pool_y;     // Max pooling position (0-2)
    reg [2:0] pool_window_x, pool_window_y; // Position within pooling window (0-2)
    reg [3:0] pool_src_x, pool_src_y;     // Current coordinates for max pooling window
    
    // Convolution pipeline stage registers
    reg signed [7:0] pixel_buffer;
    reg signed [7:0] filter_buffer;
    reg signed [15:0] product_stage1;
    reg signed [15:0] sum_stage2;
    
    // Convolution output buffer (7x7)
    reg signed [15:0] conv_buffer [0:6][0:6];
    
    // ReLU output buffer
    reg signed [15:0] relu_buffer [0:6][0:6];
    
    // Max pooling output buffer (3x3)
    reg signed [15:0] pool_buffer [0:2][0:2];
    
    reg [2:0] out_x, out_y;
    reg signed [15:0] relu_in;
    reg signed [15:0] relu_out;
    reg signed [15:0] pool_max;
    
    // Output stage registers
    reg [3:0] out_idx;
    reg [7:0] output_count;
    reg signed [15:0] output_values [0:8]; // Store all 9 outputs in a flat array
    
    // Debug counter for convolution
    integer conv_debug_count;
    
    // Counters and flags
    reg [10:0] window_pixel_count;
    reg window_complete;
    reg conv_complete;
    reg relu_complete;
    reg pool_complete;
    reg output_prepared;
    reg output_complete;
    
    integer i, j;
    
    
    always @(*) begin
        if (state == LOAD_WINDOW || state == CONV) begin
            pixel_addr = (conv_y + window_y) * IMG_SIZE + (conv_x + window_x);
            filter_addr = window_y * FILTER_SIZE + window_x;
        end else begin
            pixel_addr = 11'd0;
            filter_addr = 7'd0;
        end
    end
    
    // FSM
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
        end else begin
            state <= next_state;
        end
    end
    
    // Next state logic
    always @(*) begin
        next_state = state;
        
        case (state)
            IDLE: begin
                if (go) next_state = LOAD_WINDOW;
            end
            
            LOAD_WINDOW: begin
                if (window_complete) next_state = CONV;
            end
            
            CONV: begin
                if (conv_complete) next_state = RELU;
            end
            
            RELU: begin
                if (relu_complete) next_state = POOL;
            end
            
            POOL: begin
                if (pool_complete) next_state = PREPARE_OUTPUT;
            end
            
            PREPARE_OUTPUT: begin
                if (output_prepared) next_state = OUTPUT_RESULTS;
            end
            
            OUTPUT_RESULTS: begin
                if (output_complete) next_state = DONE_STATE;
            end
            
            DONE_STATE: begin
                next_state = IDLE;
            end
            
            default: next_state = IDLE;
        endcase
    end
    
    // Main control logic
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // Reset all registers and flags
            conv_x <= 0;
            conv_y <= 0;
            window_x <= 0;
            window_y <= 0;
            out_x <= 0;
            out_y <= 0;
            pool_x <= 0;
            pool_y <= 0;
            pool_window_x <= 0;
            pool_window_y <= 0;
            pool_src_x <= 0;
            pool_src_y <= 0;
            out_idx <= 0;
            output_count <= 0;
            
            window_pixel_count <= 0;
            window_complete <= 0;
            conv_complete <= 0;
            relu_complete <= 0;
            pool_complete <= 0;
            output_prepared <= 0;
            output_complete <= 0;
            
            pixel_rd_en <= 0;
            filter_rd_en <= 0;
            
            done <= 0;
            output_valid <= 0;
            output_data <= 0;
            
            // Reset pipeline registers
            pixel_buffer <= 0;
            filter_buffer <= 0;
            product_stage1 <= 0;
            sum_stage2 <= 0;
            
            // Reset pooling max
            pool_max <= 16'h8000; // -32768
            
            // Reset debug counter
            conv_debug_count <= 0;
            
            // Clear all buffers
            for (i = 0; i < 7; i = i + 1) begin
                for (j = 0; j < 7; j = j + 1) begin
                    conv_buffer[i][j] <= 0;
                    relu_buffer[i][j] <= 0;
                end
            end
            
            for (i = 0; i < 3; i = i + 1) begin
                for (j = 0; j < 3; j = j + 1) begin
                    pool_buffer[i][j] <= 0;
                end
            end
            
            for (i = 0; i < 9; i = i + 1) begin
                output_values[i] <= 0;
            end
        end else begin
            // Default values
            pixel_rd_en <= 0;
            filter_rd_en <= 0;
            window_complete <= 0;
            conv_complete <= 0;
            relu_complete <= 0;
            pool_complete <= 0;
            output_prepared <= 0;
            output_complete <= 0;
            done <= 0;
            
            case (state)
                IDLE: begin
                    // Reset counters and indices
                    conv_x <= 0;
                    conv_y <= 0;
                    window_x <= 0;
                    window_y <= 0;
                    out_x <= 0;
                    out_y <= 0;
                    pool_x <= 0;
                    pool_y <= 0;
                    pool_window_x <= 0;
                    pool_window_y <= 0;
                    pool_src_x <= 0;
                    pool_src_y <= 0;
                    out_idx <= 0;
                    output_count <= 0;
                    window_pixel_count <= 0;
                    
                    // Clear sum and product registers
                    sum_stage2 <= 0;
                    product_stage1 <= 0;
                    
                    conv_debug_count <= 0;
                    output_valid <= 0;
                    
                    if (go) begin
                        $display("DEBUG: Starting processing");
                    end
                end
                
                LOAD_WINDOW: begin
                    // Begin loading window pixels and filter coefficients
                    pixel_rd_en <= 1;
                    filter_rd_en <= 1;
                    
                    if (window_pixel_count == 0 && window_x == 0 && window_y == 0) begin
                        $display("DEBUG: Loading window at position (%0d,%0d)", conv_y, conv_x);
                    end
                    
                    // Update window position
                    if (window_pixel_count == FILTER_SIZE * FILTER_SIZE - 1) begin
                        window_complete <= 1;
                        window_pixel_count <= 0;
                        
                        $display("DEBUG: Window loading complete at position (%0d,%0d)", conv_y, conv_x);
                    end else begin
                        window_pixel_count <= window_pixel_count + 1;
                        
                        // Update window coordinates
                        if (window_x == FILTER_SIZE - 1) begin
                            window_x <= 0;
                            window_y <= window_y + 1;
                        end else begin
                            window_x <= window_x + 1;
                        end
                    end
                end
                
                CONV: begin
                    // Two-stage pipelined convolution processor
                    
                    // Stage 1: Multiply pixel and filter
                    pixel_buffer <= pixel_data;
                    filter_buffer <= filter_data;
                    
                    // Both inputs are signed 8-bit values
                    product_stage1 <= $signed(pixel_data) * $signed(filter_data);
                    
                    // Stage 2: Accumulate products
                    sum_stage2 <= sum_stage2 + product_stage1;
                    
                    // Fetch next pixel and filter value
                    pixel_rd_en <= 1;
                    filter_rd_en <= 1;
                    
                    // Update window position
                    if (window_pixel_count == FILTER_SIZE * FILTER_SIZE - 1) begin
                        // Complete window processed - store convolution result
                        conv_buffer[out_y][out_x] <= sum_stage2 + product_stage1;
                        
                        // Print convolution result to console
                        $display("CONVOLUTION RESULT: out(%2d,%2d) = %7d", 
                                 out_y, out_x, $signed(sum_stage2 + product_stage1));
                        
                        // Reset for next window - ensure a complete reset
                        window_pixel_count <= 0;
                        window_x <= 0;
                        window_y <= 0;
                        sum_stage2 <= 0;           // Clear accumulator
                        product_stage1 <= 0;       // Clear product
                        pixel_buffer <= 0;         // Clear pixel buffer
                        filter_buffer <= 0;        // Clear filter buffer
                        
                        // Move to next convolution position
                        if (out_x == CONV_OUT_SIZE - 1) begin
                            out_x <= 0;
                            if (out_y == CONV_OUT_SIZE - 1) begin
                                // All convolutions done
                                $display("DEBUG: All convolutions completed");
                                $display("=== CONVOLUTION BUFFER DUMP ===");
                                for (i = 0; i < CONV_OUT_SIZE; i = i + 1) begin
                                    for (j = 0; j < CONV_OUT_SIZE; j = j + 1) begin
                                        $display("conv_buffer[%0d][%0d] = %0d", i, j, $signed(conv_buffer[i][j]));
                                    end
                                end
                                
                                conv_complete <= 1;
                                out_y <= 0;
                                out_x <= 0;
                            end else begin
                                out_y <= out_y + 1;
                                conv_y <= conv_y + STRIDE;
                            end
                            conv_x <= 0;
                        end else begin
                            out_x <= out_x + 1;
                            conv_x <= conv_x + STRIDE;
                        end
                    end else begin
                        window_pixel_count <= window_pixel_count + 1;
                        
                        // Update window coordinates
                        if (window_x == FILTER_SIZE - 1) begin
                            window_x <= 0;
                            window_y <= window_y + 1;
                        end else begin
                            window_x <= window_x + 1;
                        end
                    end
                end
                
                RELU: begin
                    // Apply ReLU
                    // Read from conv_buffer and write to relu_buffer
                    
                    // Get current convolution value
                    relu_in = conv_buffer[out_y][out_x];
                    
                    // Apply ReLU function
                    if (relu_in > 0) begin
                        relu_out = relu_in;
                    end else begin
                        relu_out = 0;
                    end
                    
                    // Store to separate relu buffer
                    relu_buffer[out_y][out_x] <= relu_out;
                    
                    $display("DEBUG: ReLU at (%0d,%0d): %0d -> %0d", 
                             out_y, out_x, relu_in, relu_out);
                    
                    // Move to next position
                    if (out_x == CONV_OUT_SIZE - 1) begin
                        out_x <= 0;
                        if (out_y == CONV_OUT_SIZE - 1) begin
                            // All ReLUs done
                            relu_complete <= 1;
                            
                            $display("DEBUG: All ReLU operations completed");
                            $display("=== RELU BUFFER SAMPLES ===");
                            $display("relu_buffer[0][0] = %0d", $signed(relu_buffer[0][0]));
                            $display("relu_buffer[0][1] = %0d", $signed(relu_buffer[0][1]));
                            $display("relu_buffer[1][0] = %0d", $signed(relu_buffer[1][0]));
                            $display("relu_buffer[3][3] = %0d", $signed(relu_buffer[3][3]));
                            $display("relu_buffer[6][6] = %0d", $signed(relu_buffer[6][6]));
                            
                            out_y <= 0;
                            out_x <= 0;
                        end else begin
                            out_y <= out_y + 1;
                        end
                    end else begin
                        out_x <= out_x + 1;
                    end
                end
                
                POOL: begin
                    // First time in this pool window, initialize pool_max
                    if (pool_window_x == 0 && pool_window_y == 0) begin
                        pool_max <= 16'h8000; // Minimum value (-32768)
                        
                        $display("DEBUG: Starting pooling for output (%0d,%0d)", pool_x+1, pool_y+1);
                    end
                    
                    // MATLAB: xlo = xcount*Pool_s - 1;  (row coordinate)
                    // MATLAB: ylo = ycount*Pool_s - 1;  (column coordinate)
                    pool_src_y = (pool_x+1) * POOL_S - 1 + pool_window_y; // Row coordinate
                    pool_src_x = (pool_y+1) * POOL_S - 1 + pool_window_x; // Column coordinate
                    
                    if (pool_window_x == 0 && pool_window_y == 0) begin
                        $display("DEBUG: Pool window (%0d,%0d) scanning ReLU region from (%0d,%0d) to (%0d,%0d)",
                                 pool_x+1, pool_y+1, 
                                 pool_src_y, pool_src_x,
                                 pool_src_y + POOL_Z - 1, pool_src_x + POOL_Z - 1);
                    end
                    
                    // Check if this position is in bounds of the ReLU buffer
                    if (pool_src_y < CONV_OUT_SIZE && pool_src_x < CONV_OUT_SIZE &&
                        pool_src_y >= 0 && pool_src_x >= 0) begin
                        
                        relu_in = relu_buffer[pool_src_y][pool_src_x];
                        
                        if (relu_in > pool_max) begin
                            pool_max <= relu_in;
                            
                            $display("DEBUG: Found new max for pool (%0d,%0d) at ReLU(%0d,%0d): %0d -> %0d", 
                                     pool_x+1, pool_y+1, pool_src_y, pool_src_x, pool_max, relu_in);
                        end
                    end
                    
                    // Move to next position in pool window
                    if (pool_window_x == POOL_Z - 1) begin
                        pool_window_x <= 0;
                        
                        if (pool_window_y == POOL_Z - 1) begin
                            pool_buffer[pool_x][pool_y] <= pool_max;
                            
                            $display("DEBUG: Max pool result at (%0d,%0d) = %0d", 
                                     pool_x+1, pool_y+1, pool_max);
                            
                            // Reset max for next window
                            pool_max <= 16'h8000;
                            
                            // Move to next pool position
                            if (pool_x == POOL_OUT_SIZE - 1) begin
                                pool_x <= 0;
                                
                                if (pool_y == POOL_OUT_SIZE - 1) begin
                                    // All pools completed
                                    pool_complete <= 1;
                                    
                                    $display("DEBUG: All pooling operations completed");
                                    // Print all pooling results
                                    $display("=== POOL BUFFER CONTENTS ===");
                                    for (i = 0; i < POOL_OUT_SIZE; i = i + 1) begin
                                        for (j = 0; j < POOL_OUT_SIZE; j = j + 1) begin
                                            $display("pool_buffer[%0d][%0d] = %0d", i, j, $signed(pool_buffer[i][j]));
                                        end
                                    end
                                    
                                    // Reset indices
                                    pool_window_x <= 0;
                                    pool_window_y <= 0;
                                end else begin
                                    pool_y <= pool_y + 1;
                                    // Reset window indices
                                    pool_window_x <= 0;
                                    pool_window_y <= 0;
                                end
                            end else begin
                                pool_x <= pool_x + 1;
                                // Reset window indices
                                pool_window_x <= 0;
                                pool_window_y <= 0;
                            end
                        end else begin
                            pool_window_y <= pool_window_y + 1;
                        end
                    end else begin
                        pool_window_x <= pool_window_x + 1;
                    end
                end
                
                PREPARE_OUTPUT: begin
                    output_values[0] <= pool_buffer[0][0]; // (1,1)
                    output_values[1] <= pool_buffer[1][0]; // (2,1)
                    output_values[2] <= pool_buffer[2][0]; // (3,1)
                    output_values[3] <= pool_buffer[0][1]; 
                    output_values[4] <= pool_buffer[1][1]; 
                    output_values[5] <= pool_buffer[2][1]; 
                    output_values[6] <= pool_buffer[0][2]; 
                    output_values[7] <= pool_buffer[1][2]; 
                    output_values[8] <= pool_buffer[2][2]; 
                    
                    $display("DEBUG: Preparing output values:");
                    $display("output_values[0] = %0d (0,0) <- pool_buffer[0][0]", $signed(pool_buffer[0][0]));
                    $display("output_values[1] = %0d (1,0) <- pool_buffer[1][0]", $signed(pool_buffer[1][0]));
                    $display("output_values[2] = %0d (2,0) <- pool_buffer[2][0]", $signed(pool_buffer[2][0]));
                    $display("output_values[3] = %0d (0,1) <- pool_buffer[0][1]", $signed(pool_buffer[0][1]));
                    $display("output_values[4] = %0d (1,1) <- pool_buffer[1][1]", $signed(pool_buffer[1][1]));
                    $display("output_values[5] = %0d (2,1) <- pool_buffer[2][1]", $signed(pool_buffer[2][1]));
                    $display("output_values[6] = %0d (0,2) <- pool_buffer[0][2]", $signed(pool_buffer[0][2]));
                    $display("output_values[7] = %0d (1,2) <- pool_buffer[1][2]", $signed(pool_buffer[1][2]));
                    $display("output_values[8] = %0d (2,2) <- pool_buffer[2][2]", $signed(pool_buffer[2][2]));
                    
                    out_idx <= 0;
                    output_count <= 0;
                    output_prepared <= 1;
                end
                
                OUTPUT_RESULTS: begin
                    
                    // First cycle: set output_valid and output_data
                    if (output_count == 0) begin
                        output_valid <= 1;
                        output_data <= output_values[out_idx];
                        
                        $display("DEBUG: Sending output %0d: value=%0d with valid=1", 
                                 out_idx, $signed(output_values[out_idx]));
                    end 
                    // Middle cycles: keep output_valid high for sufficient duration
                    else if (output_count < 10) begin
                        // Maintain output_valid and output_data
                    end 
                    // Last cycle: toggle output_valid low to create pulse
                    else if (output_count == 10) begin
                        output_valid <= 0;
                        
                        $display("DEBUG: Setting output_valid=0 for output %0d", out_idx);
                    end
                    
                    // Move to next output after 20 cycles
                    output_count <= output_count + 1;
                    
                    if (output_count == 19) begin
                        output_count <= 0;
                        
                        if (out_idx == 8) begin
                            // All outputs sent
                            output_complete <= 1;
                            
                            $display("DEBUG: All outputs sent, moving to DONE state");
                        end else begin
                            out_idx <= out_idx + 1;
                        end
                    end
                end
                
                DONE_STATE: begin
                    output_valid <= 0;
                    done <= 1;
                    
                    $display("DEBUG: Processor done signal asserted");
                end
                
                default: begin
                end
            endcase
        end
    end

endmodule