module fft_rotator #(
    parameter index_bits = 4,        // log2(FFT_SIZE), e.g., 4 for 16-point FFT
    parameter data_width = 32,
    parameter fixed_point_fractional_bits = 16, // Number of fractional bits in fixed-point representation
    parameter sine_lut_values [0:2**index_bits-1] = '{
        0, 4096, 8192, 11585, 16384, 11585, 8192, 4096,
        0, -4096, -8192, -11585, -16384, -11585, -8192, -4096
    }, // Example LUT values for sine
    parameter cosine_lut_values [0:2**index_bits-1] = '{
        16384, 11585, 8192, 4096, 0, -4096, -8192, -11585,
        -16384, -11585, -8192, -4096, 0, 4096, 8192, 11585
    } // Example LUT values for cosine
)(
    input  wire                    rst,
    input  signed [data_width-1:0] in_data_re,
    input  signed [data_width-1:0] in_data_im,
    input         [index_bits-1:0] lut_index,
    output signed [data_width-1:0] out_data_re,
    output signed [data_width-1:0] out_data_im
);

    // Lookup tables for cosine and sine values
    reg signed [data_width-1:0] cos_lut [0:2**index_bits-1];
    reg signed [data_width-1:0] sin_lut [0:2**index_bits-1];

    wire signed [data_width-1:0] cos_angle;
    wire signed [data_width-1:0] sin_angle;

    // Synchronous reset-driven initialization of LUTs from parameter arrays
    // Use an integer loop index for synthesis-friendly for-loop inside always
    localparam integer LUT_SIZE = 2**index_bits;
    integer i;

    always @(posedge rst) begin
        if (rst) begin
            for (i = 0; i < LUT_SIZE; i = i + 1) begin
                cos_lut[i] <= cosine_lut_values[i];
                sin_lut[i] <= sine_lut_values[i];
            end
        end
    end

    // Read cosine and sine values from the LUTs using the provided index
    assign cos_angle = cos_lut[lut_index];
    assign sin_angle = sin_lut[lut_index];

    // Rotate the input data (multiplication results may be wider than data_width)
    wire signed [2*data_width-1:0] mult_re = in_data_re * cos_angle - in_data_im * sin_angle;
    wire signed [2*data_width-1:0] mult_im = in_data_re * sin_angle + in_data_im * cos_angle;

    assign out_data_re = mult_re[2*data_width-1 -: data_width] >> fixed_point_fractional_bits;
    assign out_data_im = mult_im[2*data_width-1 -: data_width] >> fixed_point_fractional_bits;

endmodule