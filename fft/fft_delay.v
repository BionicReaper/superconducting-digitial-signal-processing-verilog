module fft_delay #(
    parameter delay_cycles = 4,
    parameter data_width = 32
)(
    input clk,
    input rst,
    input signed [data_width-1:0] in_data_re,
    input signed [data_width-1:0] in_data_im,
    output signed [data_width-1:0] out_data_re,
    output signed [data_width-1:0] out_data_im
);

    // Shift registers for delay
    reg signed [data_width-1:0] shift_reg_re [0:delay_cycles-1];
    reg signed [data_width-1:0] shift_reg_im [0:delay_cycles-1];

    integer i;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            // Initialize shift registers to zero on reset
            for (i = 0; i < delay_cycles; i = i + 1) begin
                shift_reg_re[i] <= 0;
                shift_reg_im[i] <= 0;
            end
        end else begin
            // Shift data through the registers
            shift_reg_re[0] <= in_data_re;
            shift_reg_im[0] <= in_data_im;
            for (i = 1; i < delay_cycles; i = i + 1) begin
                shift_reg_re[i] <= shift_reg_re[i-1];
                shift_reg_im[i] <= shift_reg_im[i-1];
            end
        end
    end

    // Output the delayed data
    assign out_data_re = shift_reg_re[delay_cycles-1];
    assign out_data_im = shift_reg_im[delay_cycles-1];
endmodule