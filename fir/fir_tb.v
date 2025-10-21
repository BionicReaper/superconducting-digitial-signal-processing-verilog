`timescale 1ns / 1ps

module fir_tb;

    // Test parameters
    localparam DATA_WIDTH = 8;
    localparam CLK_PERIOD = 10;
    
    // Test configurations: {input_count, taps}
    integer test_configs [0:7][0:1];
    integer config_idx;
    
    // DUT signals
    reg clk;
    reg signed [32*DATA_WIDTH-1:0] in_data;  // Max size for 32 inputs
    reg signed [32*DATA_WIDTH-1:0] coeffs;   // Max size for 32 taps
    reg signed [32*DATA_WIDTH-1:0] out_data; // Max size for 32 outputs
    
    // Test variables
    integer i, j;
    integer current_input_count;
    integer current_taps;
    integer errors;
    
    // Initialize test configurations
    initial begin
        // {input_count, taps}
        test_configs[0][0] = 1; test_configs[0][1] = 4;
        test_configs[1][0] = 1; test_configs[1][1] = 8;
        test_configs[2][0] = 2; test_configs[2][1] = 4;
        test_configs[3][0] = 2; test_configs[3][1] = 8;
        test_configs[4][0] = 4; test_configs[4][1] = 4;
        test_configs[5][0] = 4; test_configs[5][1] = 8;
        test_configs[6][0] = 8; test_configs[6][1] = 4;
        test_configs[7][0] = 8; test_configs[7][1] = 8;
    end
    
    // Clock generation
    initial begin
        clk = 0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end
    
    // Main test sequence
    initial begin
        $display("========================================");
        $display("FIR Filter Testbench");
        $display("========================================");
        
        errors = 0;
        
        // Test each configuration
        for (config_idx = 0; config_idx < 8; config_idx = config_idx + 1) begin
            current_input_count = test_configs[config_idx][0];
            current_taps = test_configs[config_idx][1];
            
            $display("\n----------------------------------------");
            $display("Testing: input_count=%0d, taps=%0d", current_input_count, current_taps);
            $display("----------------------------------------");
            
            // Run test for this configuration
            run_test(current_input_count, current_taps);
        end
        
        $display("\n========================================");
        if (errors == 0)
            $display("ALL TESTS PASSED!");
        else
            $display("TESTS FAILED: %0d errors", errors);
        $display("========================================");
        
        $finish;
    end
    
    // Task to run a test for a specific configuration
    task run_test;
        input integer input_cnt;
        input integer tap_cnt;
        reg signed [DATA_WIDTH-1:0] input_stream [0:160]; // Stream of input samples
        reg signed [DATA_WIDTH-1:0] test_coeffs [0:31];
        reg signed [DATA_WIDTH-1:0] expected_output [0:160];
        reg signed [DATA_WIDTH-1:0] actual_output [0:31];
        integer cycle;
        integer k, m, n;
        integer sample_idx;
        integer mismatch;
        
        begin
            // Create an input stream (simulating real signal samples)
            for (k = 0; k < 160; k = k + 1) begin
                input_stream[k] = (($urandom) % 7) - 3;
            end
            
            // Initialize coefficients (all 2s for simple verification)
            for (k = 0; k < tap_cnt; k = k + 1) begin
                test_coeffs[k] = (($urandom) % 7) - 3;
            end

            // Print input stream
            $display("Input stream:");
            for (k = 0; k < 160; k = k + 1) begin
                if (k % 16 == 0)
                    $write("  [%3d-%3d]: ", k, k+15);
                $write("%3d ", $signed(input_stream[k]));
                if (k % 16 == 15)
                    $write("\n");
            end
            $display("");

            // Compute expected outputs
            for (k = 0; k < 160; k = k + 1) begin
                expected_output[k] = 0;
                for (m = 0; m < tap_cnt; m = m + 1) begin
                    if (k - m >= 0)
                        expected_output[k] = expected_output[k] + input_stream[k - m] * test_coeffs[m];
                end
            end
            
            // Pack coefficients (constant throughout test)
            coeffs = 0;
            for (k = 0; k < tap_cnt; k = k + 1) begin
                coeffs[k*DATA_WIDTH +: DATA_WIDTH] = test_coeffs[k];
            end
            
            // Reset delay elements with zeros
            in_data = 0;
            for(k = 0; k < tap_cnt - 1; k = k + 1) begin
                @(posedge clk);
            end

            // Process the input stream
            sample_idx = 0;
            for (cycle = 0; cycle < 20; cycle = cycle + 1) begin
                @(posedge clk);
                // Pack next batch of inputs from the stream
                in_data = 0;
                for (k = 0; k < input_cnt; k = k + 1) begin
                    in_data[k*DATA_WIDTH +: DATA_WIDTH] = input_stream[sample_idx];
                    sample_idx = sample_idx + 1;
                end

                @(negedge clk);
                
                // Extract outputs
                for (k = 0; k < input_cnt; k = k + 1) begin
                    actual_output[k] = out_data[k*DATA_WIDTH +: DATA_WIDTH];
                end
                
                // Display and verify
                $write("\nCycle %2d: \n", cycle);
                for (k = 0; k < input_cnt; k = k + 1) begin
                    $write("x[%0d]=%4d ", k, $signed(in_data[k*DATA_WIDTH +: DATA_WIDTH]));
                end
                for (k = 0; k < input_cnt; k = k + 1) begin
                    if (actual_output[k] === {DATA_WIDTH{1'bx}}) begin
                        $write("y[%0d]=XXXX (exp=%4d) ", k, 
                               $signed(expected_output[k + cycle * input_cnt][DATA_WIDTH-1:0]));
                    end else begin
                        $write("y[%0d]=%4d (exp=%4d) ", k, $signed(actual_output[k]), 
                               $signed(expected_output[k + cycle * input_cnt][DATA_WIDTH-1:0]));
                    end
                end
                
                // Check for mismatches (only after initial fill cycles)
                mismatch = 0;
                for (k = 0; k < input_cnt; k = k + 1) begin
                    // Skip comparison if output has X's
                    if (actual_output[k] === {DATA_WIDTH{1'bx}}) begin
                        $write(" <-- OUTPUT HAS X's!");
                        mismatch = 1;
                        errors = errors + 1;
                    end else if (actual_output[k] !== expected_output[k + cycle * input_cnt][DATA_WIDTH-1:0]) begin
                        mismatch = 1;
                        errors = errors + 1;
                    end
                end
                
                if (mismatch)
                    $write(" <-- MISMATCH!");
                $write("\n");
            end
        end
    endtask
    
    // Instantiate DUT based on current configuration
    // We'll use generate blocks for all possible configurations
    
    // Configuration 1x4
    wire signed [1*DATA_WIDTH-1:0] out_1_4;
    fir #(.input_count(1), .taps(4), .data_width(DATA_WIDTH), .pipelined(0))
        dut_1_4 (
            .clk(clk),
            .in_data(in_data[1*DATA_WIDTH-1:0]),
            .coeffs(coeffs[4*DATA_WIDTH-1:0]),
            .out_data(out_1_4)
        );
    
    // Configuration 1x8
    wire signed [1*DATA_WIDTH-1:0] out_1_8;
    fir #(.input_count(1), .taps(8), .data_width(DATA_WIDTH), .pipelined(0))
        dut_1_8 (
            .clk(clk),
            .in_data(in_data[1*DATA_WIDTH-1:0]),
            .coeffs(coeffs[8*DATA_WIDTH-1:0]),
            .out_data(out_1_8)
        );
    
    // Configuration 2x4
    wire signed [2*DATA_WIDTH-1:0] out_2_4;
    fir #(.input_count(2), .taps(4), .data_width(DATA_WIDTH), .pipelined(0))
        dut_2_4 (
            .clk(clk),
            .in_data(in_data[2*DATA_WIDTH-1:0]),
            .coeffs(coeffs[4*DATA_WIDTH-1:0]),
            .out_data(out_2_4)
        );
    
    // Configuration 2x8
    wire signed [2*DATA_WIDTH-1:0] out_2_8;
    fir #(.input_count(2), .taps(8), .data_width(DATA_WIDTH), .pipelined(0))
        dut_2_8 (
            .clk(clk),
            .in_data(in_data[2*DATA_WIDTH-1:0]),
            .coeffs(coeffs[8*DATA_WIDTH-1:0]),
            .out_data(out_2_8)
        );
    
    // Configuration 4x4
    wire signed [4*DATA_WIDTH-1:0] out_4_4;
    fir #(.input_count(4), .taps(4), .data_width(DATA_WIDTH), .pipelined(0))
        dut_4_4 (
            .clk(clk),
            .in_data(in_data[4*DATA_WIDTH-1:0]),
            .coeffs(coeffs[4*DATA_WIDTH-1:0]),
            .out_data(out_4_4)
        );
    
    // Configuration 4x8
    wire signed [4*DATA_WIDTH-1:0] out_4_8;
    fir #(.input_count(4), .taps(8), .data_width(DATA_WIDTH), .pipelined(0))
        dut_4_8 (
            .clk(clk),
            .in_data(in_data[4*DATA_WIDTH-1:0]),
            .coeffs(coeffs[8*DATA_WIDTH-1:0]),
            .out_data(out_4_8)
        );
    
    // Configuration 8x4
    wire signed [8*DATA_WIDTH-1:0] out_8_4;
    fir #(.input_count(8), .taps(4), .data_width(DATA_WIDTH), .pipelined(0))
        dut_8_4 (
            .clk(clk),
            .in_data(in_data[8*DATA_WIDTH-1:0]),
            .coeffs(coeffs[4*DATA_WIDTH-1:0]),
            .out_data(out_8_4)
        );
    
    // Configuration 8x8
    wire signed [8*DATA_WIDTH-1:0] out_8_8;
    fir #(.input_count(8), .taps(8), .data_width(DATA_WIDTH), .pipelined(0))
        dut_8_8 (
            .clk(clk),
            .in_data(in_data[8*DATA_WIDTH-1:0]),
            .coeffs(coeffs[8*DATA_WIDTH-1:0]),
            .out_data(out_8_8)
        );
    
    // Multiplex outputs based on current configuration
    always @(*) begin
        case (config_idx)
            0: out_data = {{31*DATA_WIDTH{1'b0}}, out_1_4};
            1: out_data = {{31*DATA_WIDTH{1'b0}}, out_1_8};
            2: out_data = {{30*DATA_WIDTH{1'b0}}, out_2_4};
            3: out_data = {{30*DATA_WIDTH{1'b0}}, out_2_8};
            4: out_data = {{28*DATA_WIDTH{1'b0}}, out_4_4};
            5: out_data = {{28*DATA_WIDTH{1'b0}}, out_4_8};
            6: out_data = {{24*DATA_WIDTH{1'b0}}, out_8_4};
            7: out_data = {{24*DATA_WIDTH{1'b0}}, out_8_8};
            default: out_data = 0;
        endcase
    end

endmodule
