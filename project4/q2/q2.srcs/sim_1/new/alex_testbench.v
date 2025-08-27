`timescale 1ns / 1ps
`define SIMULATION 1

module alex_testbench();
    // Clock and reset
    reg clk;
    reg rst_n;
    
    // DUT interface signals
    reg [7:0] pixel_data_in;
    reg pixel_valid;
    wire pixel_ready;
    
    reg [7:0] filter_data_in;
    reg filter_valid;
    wire filter_ready;
    
    reg go;
    wire done;
    
    wire [15:0] output_data;
    wire output_valid;
    
    // Parameters
    parameter IMG_SIZE = 35;
    parameter FILTER_SIZE = 11;
    parameter CONV_OUT_SIZE = 7;
    parameter POOL_OUT_SIZE = 3;
    
    // Test data storage
    reg [7:0] pixel_mem [0:IMG_SIZE*IMG_SIZE-1];
    reg [7:0] filter_mem [0:FILTER_SIZE*FILTER_SIZE-1];
    reg [15:0] output_mem [0:POOL_OUT_SIZE*POOL_OUT_SIZE-1];
    
    // Storage for intermediate results (convolution and ReLU)
    reg signed [15:0] conv_values [0:CONV_OUT_SIZE-1][0:CONV_OUT_SIZE-1];
    reg signed [15:0] relu_values [0:CONV_OUT_SIZE-1][0:CONV_OUT_SIZE-1];
    
    // Reference data storage
    reg [15:0] ref_outputs [0:POOL_OUT_SIZE*POOL_OUT_SIZE-1];
    reg ref_outputs_loaded;
    
    // File handles and loop variables
    integer pixel_file, filter_file, output_file, ref_file;
    integer scan_ret;
    integer i, j, idx;
    integer pixel_value, filter_value, ref_value;
    
    // Counters
    integer output_wait_count;
    integer max_wait_cycles;
    integer output_count;
    
    // Control flags
    reg done_detected;
    reg early_exit;
    
    // Previous value tracking
    reg [15:0] prev_output_data;
    reg prev_output_valid;
    
    // DUT instantiation
    alex_conv_top dut(
        .clk(clk),
        .rst_n(rst_n),
        .pixel_data_in(pixel_data_in),
        .pixel_valid(pixel_valid),
        .pixel_ready(pixel_ready),
        .filter_data_in(filter_data_in),
        .filter_valid(filter_valid),
        .filter_ready(filter_ready),
        .go(go),
        .done(done),
        .output_data(output_data),
        .output_valid(output_valid)
    );
    
    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 100MHz clock
    end
    
    // Flag to track if we've captured all intermediate values
    reg all_intermediates_captured;
    
    // Flag to start capturing intermediates at the right time
    reg start_capture;
    
    // Output capture logic
    always @(posedge clk) begin
        // Capture on output_valid transitions or data changes
        if (output_valid && output_count < POOL_OUT_SIZE*POOL_OUT_SIZE && 
            (!prev_output_valid || (prev_output_data !== output_data))) begin
            
            output_mem[output_count] = output_data;
            $display("Captured output %0d: value = %0d", output_count, $signed(output_data));
            output_count = output_count + 1;
            
            // Check if all outputs collected
            if (output_count >= POOL_OUT_SIZE*POOL_OUT_SIZE) begin
                early_exit = 1;
                $display("All outputs collected!");
            end
        end
        
        // Update previous values for edge detection
        prev_output_data <= output_data;
        prev_output_valid <= output_valid;
        
        // Check done signal
        if (done) begin
            done_detected = 1;
        end
    end
    
    // Capture convolution and ReLU values at the end of processing
    always @(posedge clk) begin
        if (done_detected && !all_intermediates_captured) begin
            // Capture all intermediate values from the processor
            for (i = 0; i < CONV_OUT_SIZE; i = i + 1) begin
                for (j = 0; j < CONV_OUT_SIZE; j = j + 1) begin
                    // Access the processor's internal buffers directly using hierarchical references
                    conv_values[i][j] = dut.processor.conv_buffer[i][j];
                    relu_values[i][j] = dut.processor.relu_buffer[i][j];
                end
            end
            
            all_intermediates_captured = 1;
            $display("Captured all convolution and ReLU values from processor");
        end
    end
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst_n = 0;
        pixel_valid = 0;
        filter_valid = 0;
        go = 0;
        output_count = 0;
        done_detected = 0;
        early_exit = 0;
        prev_output_valid = 0;
        prev_output_data = 0;
        ref_outputs_loaded = 0;
        all_intermediates_captured = 0;
        start_capture = 0;
        
        // Initialize intermediate value arrays
        for (i = 0; i < CONV_OUT_SIZE; i = i + 1) begin
            for (j = 0; j < CONV_OUT_SIZE; j = j + 1) begin
                conv_values[i][j] = 0;
                relu_values[i][j] = 0;
            end
        end
        
        // Reset DUT
        #20 rst_n = 1;
        #10;
        
        // Read pixel data from file
        $display("Loading pixel data from file...");
        pixel_file = $fopen("image_data.txt", "r");
        if (pixel_file == 0) begin
            $display("Error opening image_data.txt");
            $finish;
        end
        
        for (i = 0; i < IMG_SIZE*IMG_SIZE; i = i + 1) begin
            scan_ret = $fscanf(pixel_file, "%d", pixel_value);
            if (scan_ret != 1) begin
                $display("Error reading pixel data at index %0d", i);
                $finish;
            end
            
            // Pixels should be unsigned 8-bit values (0-255)
            if (pixel_value < 0) begin
                $display("NOTICE: Clamping negative pixel value %0d at index %0d to 0", 
                         pixel_value, i);
                pixel_mem[i] = 8'd0; // Clamp to 0 instead of converting to 255
            end else begin
                pixel_mem[i] = pixel_value[7:0]; // Truncate to 8 bits
            end
        end
        $fclose(pixel_file);
        
        // Read filter data from file
        $display("Loading filter data from file...");
        filter_file = $fopen("filter_data.txt", "r");
        if (filter_file == 0) begin
            $display("Error opening filter_data.txt");
            $finish;
        end
        
        for (i = 0; i < FILTER_SIZE*FILTER_SIZE; i = i + 1) begin
            scan_ret = $fscanf(filter_file, "%d", filter_value);
            if (scan_ret != 1) begin
                $display("Error reading filter data at index %0d", i);
                $finish;
            end
            // Store as 8-bit value (will be interpreted as signed by the processor)
            filter_mem[i] = filter_value[7:0];
        end
        $fclose(filter_file);
        
        // Read reference output data
        ref_file = $fopen("max_pool_output.txt", "r");
        if (ref_file != 0) begin
            $display("Loading reference output data...");
            for (i = 0; i < POOL_OUT_SIZE*POOL_OUT_SIZE; i = i + 1) begin
                scan_ret = $fscanf(ref_file, "%d", ref_value);
                if (scan_ret != 1) begin
                    $display("Error reading reference output at index %0d", i);
                    i = POOL_OUT_SIZE*POOL_OUT_SIZE; // Exit the loop
                end else begin
                    ref_outputs[i] = ref_value;
                    $display("Reference output %0d: %0d", i, $signed(ref_outputs[i]));
                end
            end
            $fclose(ref_file);
            ref_outputs_loaded = 1;
        end else begin
            $display("Reference output file not found - skipping reference data");
        end
        
        // Display sample values
        $display("Sample pixel values:");
        $display("pixel_mem[0] = %0d (0,0)", pixel_mem[0]);
        $display("pixel_mem[1] = %0d (0,1)", pixel_mem[1]);
        $display("pixel_mem[35] = %0d (1,0)", pixel_mem[IMG_SIZE]);
        
        $display("Sample filter values (signed):");
        $display("filter_mem[0] = %0d (0,0)", $signed(filter_mem[0]));
        $display("filter_mem[1] = %0d (0,1)", $signed(filter_mem[1]));
        $display("filter_mem[11] = %0d (1,0)", $signed(filter_mem[FILTER_SIZE]));
        
        // Load pixel data into DUT
        $display("Feeding pixel data to DUT...");
        for (i = 0; i < IMG_SIZE*IMG_SIZE; i = i + 1) begin
            @(posedge clk);
            if (pixel_ready) begin
                pixel_data_in = pixel_mem[i];
                pixel_valid = 1;
                
                // Debug sample values
                if (i < 5 || i % 500 == 0) begin
                    $display("Sending pixel[%0d] = %0d", i, pixel_mem[i]);
                end
            end else begin
                i = i - 1; // Try again if not ready
            end
            @(posedge clk);
            pixel_valid = 0;
        end
        
        // Load filter data into DUT
        $display("Feeding filter data to DUT...");
        for (i = 0; i < FILTER_SIZE*FILTER_SIZE; i = i + 1) begin
            @(posedge clk);
            if (filter_ready) begin
                filter_data_in = filter_mem[i];
                filter_valid = 1;
                
                // Debug sample values
                if (i < 5 || i % 50 == 0) begin
                    $display("Sending filter[%0d] = %0d", i, $signed(filter_mem[i]));
                end
            end else begin
                i = i - 1; // Try again if not ready
            end
            @(posedge clk);
            filter_valid = 0;
        end
        
        // Start processing
        $display("Starting processing...");
        @(posedge clk);
        go = 1;
        @(posedge clk);
        go = 0;
        
        // Enable intermediate value capture
        start_capture = 1;
        
        // Wait for completion with sufficient timeout
        $display("Waiting for completion...");
        output_wait_count = 0;
        max_wait_cycles = 5000000;
        
        // Wait for done signal or all outputs to be collected
        while (!done_detected && !early_exit && output_wait_count < max_wait_cycles) begin
            @(posedge clk);
            output_wait_count = output_wait_count + 1;
            
            // Print status periodically
            if (output_wait_count % 100000 == 0) begin
                $display("Still waiting... collected %0d outputs so far, cycle %0d", 
                         output_count, output_wait_count);
            end
        end
        
        // Add a small delay to ensure we get the done signal
        repeat (100) @(posedge clk);
        
        if (done_detected) begin
            $display("Processing complete! (done signal detected)");
        end else if (early_exit) begin
            $display("Processing complete! (all outputs collected)");
        end else begin
            $display("WARNING: Timeout while waiting for completion");
        end
        
        // Check output count
        if (output_count < POOL_OUT_SIZE*POOL_OUT_SIZE) begin
            $display("WARNING: Only collected %0d of %0d expected outputs", 
                     output_count, POOL_OUT_SIZE*POOL_OUT_SIZE);
        end else begin
            $display("Successfully collected all %0d outputs!", output_count);
            
            // Print the collected output values
            $display("Output values:");
            for (i = 0; i < POOL_OUT_SIZE; i = i + 1) begin
                for (j = 0; j < POOL_OUT_SIZE; j = j + 1) begin
                    idx = i*POOL_OUT_SIZE + j;
                    $display("output[%0d][%0d] = %0d", i+1, j+1, $signed(output_mem[idx]));
                end
            end
            
            // Compare with reference data if available
            if (ref_outputs_loaded) begin
                $display("\nComparing with reference outputs:");
                for (i = 0; i < POOL_OUT_SIZE*POOL_OUT_SIZE; i = i + 1) begin
                    if (output_mem[i] == ref_outputs[i]) begin
                        $display("Output %0d: MATCH - Got %0d, Expected %0d", 
                                i, $signed(output_mem[i]), $signed(ref_outputs[i]));
                    end else begin
                        $display("Output %0d: MISMATCH - Got %0d, Expected %0d", 
                                i, $signed(output_mem[i]), $signed(ref_outputs[i]));
                    end
                end
            end
        end
        
        // Wait to ensure intermediate values are captured
        repeat (50) @(posedge clk);
        
        // Manually copy values from the processor if automatic capture didn't work
        if (!all_intermediates_captured) begin
            $display("Manual capture of intermediate values...");
            for (i = 0; i < CONV_OUT_SIZE; i = i + 1) begin
                for (j = 0; j < CONV_OUT_SIZE; j = j + 1) begin
                    // Access the processor's internal buffers directly using hierarchical references
                    conv_values[i][j] = dut.processor.conv_buffer[i][j];
                    relu_values[i][j] = dut.processor.relu_buffer[i][j];
                end
            end
            all_intermediates_captured = 1;
        end
        
        // Check intermediate values
        $display("\nSample of captured convolution values:");
        $display("conv_values[0][0] = %0d", $signed(conv_values[0][0]));
        $display("conv_values[0][1] = %0d", $signed(conv_values[0][1]));
        $display("conv_values[1][0] = %0d", $signed(conv_values[1][0]));
        
        $display("\nSample of captured ReLU values:");
        $display("relu_values[0][0] = %0d", $signed(relu_values[0][0]));
        $display("relu_values[0][1] = %0d", $signed(relu_values[0][1]));
        $display("relu_values[1][0] = %0d", $signed(relu_values[1][0]));
        
        // Write results to file
        $display("Writing results to vdata.m...");
        output_file = $fopen("vdata.m", "w");
        
        // Write pixel data
        $fdisplay(output_file, "%% Pixel data");
        $fdisplay(output_file, "aa = zeros(%0d, %0d, %0d);", IMG_SIZE, IMG_SIZE, 1);
        for (i = 0; i < IMG_SIZE; i = i + 1) begin
            for (j = 0; j < IMG_SIZE; j = j + 1) begin
                idx = i*IMG_SIZE + j;
                $fdisplay(output_file, "aa(%0d, %0d, %0d) = %0d;", i+1, j+1, 1, pixel_mem[idx]);
            end
        end
        
        // Write filter data
        $fdisplay(output_file, "%% Filter data");
        $fdisplay(output_file, "f = zeros(%0d, %0d, %0d);", FILTER_SIZE, FILTER_SIZE, 1);
        for (i = 0; i < FILTER_SIZE; i = i + 1) begin
            for (j = 0; j < FILTER_SIZE; j = j + 1) begin
                idx = i*FILTER_SIZE + j;
                $fdisplay(output_file, "f(%0d, %0d, %0d) = %0d;", i+1, j+1, 1, $signed(filter_mem[idx]));
            end
        end
        
        // Write convolution output data (before ReLU)
        $fdisplay(output_file, "%% Convolution output data (before ReLU)");
        $fdisplay(output_file, "out = zeros(%0d, %0d);", CONV_OUT_SIZE, CONV_OUT_SIZE);
        for (i = 0; i < CONV_OUT_SIZE; i = i + 1) begin
            for (j = 0; j < CONV_OUT_SIZE; j = j + 1) begin
                $fdisplay(output_file, "out(%0d, %0d) = %0d;", i+1, j+1, $signed(conv_values[i][j]));
            end
        end
        
        // Write ReLU output data
        $fdisplay(output_file, "%% ReLU output data");
        $fdisplay(output_file, "out_relu = zeros(%0d, %0d);", CONV_OUT_SIZE, CONV_OUT_SIZE);
        for (i = 0; i < CONV_OUT_SIZE; i = i + 1) begin
            for (j = 0; j < CONV_OUT_SIZE; j = j + 1) begin
                $fdisplay(output_file, "out_relu(%0d, %0d) = %0d;", i+1, j+1, $signed(relu_values[i][j]));
            end
        end
        
        // Write max pooling output data
        $fdisplay(output_file, "%% Max pooling output data");
        $fdisplay(output_file, "outv = zeros(%0d, %0d);", POOL_OUT_SIZE, POOL_OUT_SIZE);
        for (i = 0; i < POOL_OUT_SIZE; i = i + 1) begin
            for (j = 0; j < POOL_OUT_SIZE; j = j + 1) begin
                idx = i*POOL_OUT_SIZE + j;
                // Only write valid collected outputs, set others to 0
                if (idx < output_count) begin
                    $fdisplay(output_file, "outv(%0d, %0d) = %0d;", i+1, j+1, $signed(output_mem[idx]));
                end else begin
                    $fdisplay(output_file, "outv(%0d, %0d) = 0; %% Missing output", i+1, j+1);
                end
            end
        end
               
        $fclose(output_file);
        $display("Simulation complete!");
        $finish;
    end
endmodule