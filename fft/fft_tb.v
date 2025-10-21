`timescale 1ns / 1ps

module fft_tb;

    parameter DATA_WIDTH = 16;
    parameter INDEX_BITS = 4;  // 16-point FFT for testing
    parameter CLK_PERIOD = 10;
    
    // DUT signals
    reg clk, rst;
    reg signed [DATA_WIDTH-1:0] in_re, in_im;
    wire signed [DATA_WIDTH-1:0] out_re, out_im;
    
    // Test variables
    integer i;
    integer cycle;
    
    // Clock generation
    initial begin
        clk = 0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end
    
    // Main test sequence
    initial begin
        $display("========================================");
        $display("FFT Testbench - %0d-point FFT", 1 << INDEX_BITS);
        $display("========================================");
        
        // Reset
        rst = 1;
        in_re = 0;
        in_im = 0;
        repeat(5) @(posedge clk);
        rst = 0;
        @(posedge clk);
        
        $display("\nTest 1: Impulse input");
        $display("Input sequence:");
        
        // Send impulse: first sample = 1, rest = 0
        for (i = 0; i < (1 << INDEX_BITS); i = i + 1) begin
            if (i == 0) begin
                in_re = 16'h7FFF;  // Max positive value (1.0 in Q15 format)
                in_im = 0;
            end else begin
                in_re = 0;
                in_im = 0;
            end
            
            $display("  Cycle %2d: Input = (%6d, %6d)", i, $signed(in_re), $signed(in_im));
            @(posedge clk);
        end
        
        // Continue clocking to flush pipeline
        $display("\nOutput sequence:");
        for (i = 0; i < (1 << INDEX_BITS) + 10; i = i + 1) begin
            in_re = 0;
            in_im = 0;
            #1;  // Sample outputs after clock edge
            $display("  Cycle %2d: Output = (%6d, %6d)", i, $signed(out_re), $signed(out_im));
            @(posedge clk);
        end
        
        $display("\n========================================");
        $display("Test 2: DC input (all 1s)");
        $display("========================================");
        
        rst = 1;
        repeat(3) @(posedge clk);
        rst = 0;
        @(posedge clk);
        
        // Send DC signal: all samples = 1
        for (i = 0; i < (1 << INDEX_BITS); i = i + 1) begin
            in_re = 16'h1000;  // 0.125 in Q15
            in_im = 0;
            @(posedge clk);
        end
        
        // Flush pipeline and observe outputs
        $display("\nOutput sequence:");
        for (i = 0; i < (1 << INDEX_BITS) + 10; i = i + 1) begin
            in_re = 0;
            in_im = 0;
            #1;
            $display("  Cycle %2d: Output = (%6d, %6d)", i, $signed(out_re), $signed(out_im));
            @(posedge clk);
        end
        
        $display("\n========================================");
        $display("Test completed");
        $display("========================================");
        $finish;
    end
    
    // Instantiate DUT - SDF architecture
    fft_r2 #(
        .index_bits(INDEX_BITS),
        .input_count(1),  // SDF
        .data_width(DATA_WIDTH)
    ) dut (
        .clk(clk),
        .rst(rst),
        .in_data_re(in_re),
        .in_data_im(in_im),
        .out_data_re(out_re),
        .out_data_im(out_im)
    );

endmodule
