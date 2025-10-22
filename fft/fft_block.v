module fft_block #(
    parameter index_bits = 4,        // log2(FFT_SIZE), e.g., 4 for 16-point FFT
    parameter data_width = 32,
    parameter fixed_point_fractional_bits = 16, // Number of fractional bits in fixed-point representation
    parameter delay_cycles = 4
)(
    input clk,
    input rst,
    input signed [data_width-1:0] in_data_re,
    input signed [data_width-1:0] in_data_im,
    input         [index_bits-1:0] lut_index,
    output signed [data_width-1:0] out_data_re,
    output signed [data_width-1:0] out_data_im
);

    wire signed [data_width-1:0] delayed_data_re;
    wire signed [data_width-1:0] delayed_data_im;
    wire signed [data_width-1:0] rotated_data_re;
    wire signed [data_width-1:0] rotated_data_im;

    // Instantiate fft_delay
    fft_delay #(
        .delay_cycles(delay_cycles),
        .data_width(data_width)
    ) delay_inst (
        .clk(clk),
        .rst(rst),
        .in_data_re(in_data_re),
        .in_data_im(in_data_im),
        .out_data_re(delayed_data_re),
        .out_data_im(delayed_data_im)
    );

    // Instantiate fft_rotator
    fft_rotator #(
        .index_bits(index_bits),
        .data_width(data_width),
        .fixed_point_fractional_bits(fixed_point_fractional_bits)
    ) rotator_inst (
        .rst(rst),
        .in_data_re(delayed_data_re),
        .in_data_im(delayed_data_im),
        .lut_index(lut_index),
        .out_data_re(rotated_data_re),
        .out_data_im(rotated_data_im)
    );

    assign out_data_re = rotated_data_re;
    assign out_data_im = rotated_data_im;