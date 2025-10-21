// SDF/MDF Stage Building Block (Figure 8)
// Includes: Mux, Delay (L), R2 Butterfly, and Multiplier
module fft_stage #(
    parameter data_width = 16,
    parameter delay_length = 8,  // L in the diagram
    parameter is_first_stage = 0 // 1 if this is the first stage (no input mux needed)
)(
    input clk,
    input rst,
    input signed [data_width-1:0] in_re,
    input signed [data_width-1:0] in_im,
    input signed [data_width-1:0] twiddle_re,
    input signed [data_width-1:0] twiddle_im,
    output signed [data_width-1:0] out_re,
    output signed [data_width-1:0] out_im
);

    // Control signal - alternates between upper/lower path every delay_length cycles
    reg [$clog2(delay_length):0] cycle_counter;
    wire path_select;
    
    always @(posedge clk or posedge rst) begin
        if (rst)
            cycle_counter <= 0;
        else if (cycle_counter == 2*delay_length - 1)
            cycle_counter <= 0;
        else
            cycle_counter <= cycle_counter + 1;
    end
    
    assign path_select = (cycle_counter >= delay_length);
    
    // Input multiplexer (2:1 mux with select signal)
    wire signed [data_width-1:0] mux_out_re, mux_out_im;
    wire signed [data_width-1:0] delay_out_re, delay_out_im;
    
    assign mux_out_re = path_select ? in_re : delay_out_re;
    assign mux_out_im = path_select ? in_im : delay_out_im;
    
    // Delay line (shift register)
    reg signed [data_width-1:0] delay_re [0:delay_length-1];
    reg signed [data_width-1:0] delay_im [0:delay_length-1];
    integer i;
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < delay_length; i = i + 1) begin
                delay_re[i] <= 0;
                delay_im[i] <= 0;
            end
        end else begin
            delay_re[0] <= in_re;
            delay_im[0] <= in_im;
            for (i = 1; i < delay_length; i = i + 1) begin
                delay_re[i] <= delay_re[i-1];
                delay_im[i] <= delay_im[i-1];
            end
        end
    end
    
    assign delay_out_re = delay_re[delay_length-1];
    assign delay_out_im = delay_im[delay_length-1];
    
    // R2 Butterfly
    wire signed [data_width-1:0] bf_out0_re, bf_out0_im;
    wire signed [data_width-1:0] bf_out1_re, bf_out1_im;
    
    butterfly_r2 #(.data_width(data_width)) bf_unit (
        .x0_re(mux_out_re),
        .x0_im(mux_out_im),
        .x1_re(in_re),
        .x1_im(in_im),
        .w_re(twiddle_re),
        .w_im(twiddle_im),
        .y0_re(bf_out0_re),
        .y0_im(bf_out0_im),
        .y1_re(bf_out1_re),
        .y1_im(bf_out1_im)
    );
    
    // Output multiplexer - selects between butterfly outputs
    assign out_re = path_select ? bf_out1_re : bf_out0_re;
    assign out_im = path_select ? bf_out1_im : bf_out0_im;

endmodule
