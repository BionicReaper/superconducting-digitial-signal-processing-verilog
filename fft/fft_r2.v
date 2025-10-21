// Top-level Radix-2 SDF/MDF FFT
// Supports both Single-path Delay Feedback (SDF) and Multi-path Delay Feedback (MDF)
module fft_r2 #(
    parameter index_bits = 10,        // log2(FFT_SIZE), e.g., 10 for 1024-point FFT
    parameter input_count = 1,        // 1 for SDF, >1 for MDF (must be power of 2)
    parameter data_width = 16         // Bit width of real/imaginary parts
)(
    input clk,
    input rst,
    // Packed inputs: [input_count-1:0] where each has real and imaginary parts
    input signed [input_count*data_width-1:0] in_data_re,
    input signed [input_count*data_width-1:0] in_data_im,
    // Packed outputs: [input_count-1:0] where each has real and imaginary parts
    output signed [input_count*data_width-1:0] out_data_re,
    output signed [input_count*data_width-1:0] out_data_im
);

    localparam FFT_SIZE = 1 << index_bits;
    localparam NUM_STAGES = index_bits;
    
    // For SDF: input_count = 1, all stages are sequential
    // For MDF: input_count > 1, first log2(input_count) stages are parallel
    localparam parallel_stages = $clog2(input_count);
    localparam sequential_stages = NUM_STAGES - parallel_stages;
    
    // Generate SDF architecture (input_count = 1)
    generate
        if (input_count == 1) begin : gen_sdf
            // Wire arrays for stage interconnections
            wire signed [data_width-1:0] stage_re [0:NUM_STAGES];
            wire signed [data_width-1:0] stage_im [0:NUM_STAGES];
            
            // Connect input
            assign stage_re[0] = in_data_re;
            assign stage_im[0] = in_data_im;
            
            // Twiddle factor ROM/wires (simplified - should be ROM in real implementation)
            wire signed [data_width-1:0] twiddle_re [0:NUM_STAGES-1];
            wire signed [data_width-1:0] twiddle_im [0:NUM_STAGES-1];
            
            genvar s;
            for (s = 0; s < NUM_STAGES; s = s + 1) begin : stages
                // Delay length for this stage: 2^(NUM_STAGES-1-s)
                localparam stage_delay = 1 << (NUM_STAGES - 1 - s);
                
                // Instantiate stage
                fft_stage #(
                    .data_width(data_width),
                    .delay_length(stage_delay),
                    .is_first_stage(s == 0)
                ) stage_inst (
                    .clk(clk),
                    .rst(rst),
                    .in_re(stage_re[s]),
                    .in_im(stage_im[s]),
                    .twiddle_re(twiddle_re[s]),
                    .twiddle_im(twiddle_im[s]),
                    .out_re(stage_re[s+1]),
                    .out_im(stage_im[s+1])
                );
                
                // Twiddle factor generation (simplified - use W_N^k = e^(-j2πk/N))
                // In real design, this should be a ROM lookup
                assign twiddle_re[s] = {1'b0, {(data_width-1){1'b1}}}; // Placeholder: 0.999...
                assign twiddle_im[s] = 0; // Placeholder: 0
            end
            
            // Connect output
            assign out_data_re = stage_re[NUM_STAGES];
            assign out_data_im = stage_im[NUM_STAGES];
            
        end else begin : gen_mdf
            // MDF architecture with parallel stages
            // TODO: Implement MDF architecture
            // This requires parallel processing paths and different interconnection pattern
            // For now, assign zero to outputs
            assign out_data_re = 0;
            assign out_data_im = 0;
            
            initial begin
                $display("ERROR: MDF architecture (input_count > 1) not yet implemented");
                $finish;
            end
        end
    endgenerate

endmodule
