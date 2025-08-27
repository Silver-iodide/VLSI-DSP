module alex_conv_top(
    input wire clk,                  // Clock input
    input wire rst_n,        
    
    // Interface for loading pixel data
    input wire [7:0] pixel_data_in,  
    input wire pixel_valid,          // Indicates valid pixel data
    output wire pixel_ready,         // Indicates module is ready for pixel data
    
    // Interface for loading filter data
    input wire [7:0] filter_data_in, 
    input wire filter_valid,         // Indicates valid filter data
    output wire filter_ready,        // Indicates module is ready for filter data
    
    input wire go,                   // Start processing signal
    output wire done,                // Processing complete signal
    
    output wire [15:0] output_data,  // 16-bit output data
    output wire output_valid         // Indicates valid output data
);
    
    // Pixel memory (35x35=1225 pixels)
    reg [7:0] pixel_mem [0:1224];
    reg [10:0] pixel_addr_wr;
    wire [10:0] pixel_addr_rd;
    wire pixel_rd_en;
    reg [7:0] pixel_data_to_proc;
    
    // Filter memory (11x11=121 coefficients)
    reg [7:0] filter_mem [0:120];
    reg [6:0] filter_addr_wr; 
    wire [6:0] filter_addr_rd;
    wire filter_rd_en;
    reg [7:0] filter_data_to_proc;
    
    // Output from processor (before registering)
    wire [15:0] proc_output_data;
    wire proc_output_valid;
    
    reg [15:0] output_data_reg;
    reg output_valid_reg;
    
    integer pixel_count, filter_count;
    
    // Initialize memory and debug counters
    initial begin
        pixel_count = 0;
        filter_count = 0;
        
        for (pixel_count = 0; pixel_count < 1225; pixel_count = pixel_count + 1) begin
            pixel_mem[pixel_count] = 8'h00;
        end
        
        for (filter_count = 0; filter_count < 121; filter_count = filter_count + 1) begin
            filter_mem[filter_count] = 8'h00;
        end
        
        // Reset counters for use in always block
        pixel_count = 0;
        filter_count = 0;
    end
    
    // Memory loading logic
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pixel_addr_wr <= 11'd0;
            filter_addr_wr <= 7'd0;
        end else begin
            // Pixel memory write logic
            if (pixel_valid && pixel_addr_wr < 11'd1225) begin
                pixel_mem[pixel_addr_wr] <= pixel_data_in;
                pixel_addr_wr <= pixel_addr_wr + 11'd1;
                
                // Track for debug - first 5 and every 100th after
                if (pixel_addr_wr < 5 || pixel_addr_wr % 100 == 0) begin
                    `ifdef SIMULATION
                    $display("TOP: Storing pixel[%0d] = %0d", pixel_addr_wr, pixel_data_in);
                    `endif
                    pixel_count = pixel_count + 1;
                end
            end
            
            // Filter memory write logic
            if (filter_valid && filter_addr_wr < 7'd121) begin
                filter_mem[filter_addr_wr] <= filter_data_in;
                filter_addr_wr <= filter_addr_wr + 7'd1;
                
                // Track for debug - first 5 and every 20th after
                if (filter_addr_wr < 5 || filter_addr_wr % 20 == 0) begin
                    `ifdef SIMULATION
                    $display("TOP: Storing filter[%0d] = %0d", filter_addr_wr, $signed(filter_data_in));
                    `endif
                    filter_count = filter_count + 1;
                end
            end
        end
    end
    
    // Memory read logic
    always @(posedge clk) begin
        if (pixel_rd_en) begin
            pixel_data_to_proc <= pixel_mem[pixel_addr_rd];
            
            // Debug the first few read operations
            if (pixel_addr_rd < 5 || pixel_addr_rd % 500 == 0) begin
                `ifdef SIMULATION
                $display("TOP: Reading pixel[%0d] = %0d for processor", 
                         pixel_addr_rd, pixel_mem[pixel_addr_rd]);
                `endif
            end
        end
        
        if (filter_rd_en) begin
            filter_data_to_proc <= filter_mem[filter_addr_rd];
            
            // Debug the first few read operations
            if (filter_addr_rd < 5 || filter_addr_rd % 50 == 0) begin
                `ifdef SIMULATION
                $display("TOP: Reading filter[%0d] = %0d for processor", 
                         filter_addr_rd, $signed(filter_mem[filter_addr_rd]));
                `endif
            end
        end
    end
    
    // Register outputs from processor
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            output_data_reg <= 16'd0;
            output_valid_reg <= 1'b0;
        end else begin
            output_data_reg <= proc_output_data;
            output_valid_reg <= proc_output_valid;
            
            // Debug output changes
            if (proc_output_valid) begin
                `ifdef SIMULATION
                $display("TOP: Registering processor output: %0d, valid=%0d", 
                         $signed(proc_output_data), proc_output_valid);
                `endif
            end
        end
    end
    
    // Ready signals
    assign pixel_ready = (pixel_addr_wr < 11'd1225);
    assign filter_ready = (filter_addr_wr < 7'd121);
    
    // Output assignments
    assign output_data = output_data_reg;
    assign output_valid = output_valid_reg;
    
    alex_processor processor(
        .clk(clk),
        .rst_n(rst_n),
        .go(go),
        .done(done),
        
        .pixel_addr(pixel_addr_rd),
        .pixel_rd_en(pixel_rd_en),
        .pixel_data(pixel_data_to_proc),
        
        .filter_addr(filter_addr_rd),
        .filter_rd_en(filter_rd_en),
        .filter_data(filter_data_to_proc),
        
        .output_data(proc_output_data),
        .output_valid(proc_output_valid)
    );

endmodule