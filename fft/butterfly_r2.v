// Radix-2 Butterfly Unit (R2) - Figure 8 implementation
// Implements: Y0 = X0 + W*X1
//             Y1 = X0 - W*X1
module butterfly_r2 #(
    parameter data_width = 16
)(
    input  signed [data_width-1:0] x0_re,  // First input - real part
    input  signed [data_width-1:0] x0_im,  // First input - imaginary part
    input  signed [data_width-1:0] x1_re,  // Second input - real part
    input  signed [data_width-1:0] x1_im,  // Second input - imaginary part
    input  signed [data_width-1:0] w_re,   // Twiddle factor - real part
    input  signed [data_width-1:0] w_im,   // Twiddle factor - imaginary part
    output signed [data_width-1:0] y0_re,  // First output - real part
    output signed [data_width-1:0] y0_im,  // First output - imaginary part
    output signed [data_width-1:0] y1_re,  // Second output - real part
    output signed [data_width-1:0] y1_im   // Second output - imaginary part
);

    // Complex multiplication: (a + jb) * (c + jd) = (ac - bd) + j(ad + bc)
    wire signed [2*data_width-1:0] mult_re_1, mult_re_2;  // For real part of W*X1
    wire signed [2*data_width-1:0] mult_im_1, mult_im_2;  // For imaginary part of W*X1
    
    // W * X1 = (w_re + j*w_im) * (x1_re + j*x1_im)
    // Real part: w_re*x1_re - w_im*x1_im
    // Imag part: w_re*x1_im + w_im*x1_re
    assign mult_re_1 = w_re * x1_re;
    assign mult_re_2 = w_im * x1_im;
    assign mult_im_1 = w_re * x1_im;
    assign mult_im_2 = w_im * x1_re;
    
    // Truncate multiplier outputs to data_width (keeping upper bits for fixed-point)
    wire signed [data_width-1:0] wx1_re = (mult_re_1 - mult_re_2) >>> (data_width-1);
    wire signed [data_width-1:0] wx1_im = (mult_im_1 + mult_im_2) >>> (data_width-1);
    
    // Butterfly operations
    // Y0 = X0 + W*X1
    assign y0_re = x0_re + wx1_re;
    assign y0_im = x0_im + wx1_im;
    
    // Y1 = X0 - W*X1
    assign y1_re = x0_re - wx1_re;
    assign y1_im = x0_im - wx1_im;

endmodule
