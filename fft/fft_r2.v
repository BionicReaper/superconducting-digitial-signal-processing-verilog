module fft_r2 #(
    parameter data_width = 32         // Bit width of real/imaginary parts
)(
    input clk,
    input rst,

    input signed [data_width-1:0] in_data_re_even,
    input signed [data_width-1:0] in_data_im_even,

    input signed [data_width-1:0] in_data_re_odd,
    input signed [data_width-1:0] in_data_im_odd,

    output signed [data_width-1:0] out_data_re_plus,
    output signed [data_width-1:0] out_data_im_plus,

    output signed [data_width-1:0] out_data_re_minus,
    output signed [data_width-1:0] out_data_im_minus
);

    assign out_data_re_plus  = in_data_re_even + in_data_re_odd;
    assign out_data_im_plus  = in_data_im_even + in_data_im_odd;
    assign out_data_re_minus = in_data_re_even - in_data_re_odd;
    assign out_data_im_minus = in_data_im_even - in_data_im_odd;

endmodule
