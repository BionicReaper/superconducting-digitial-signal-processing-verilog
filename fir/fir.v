module fir #(
    parameter input_count = 4,
    parameter taps = 5,
    parameter data_width = 8,
    parameter pipelined = 1
)(
    input                                        clk,
    input  signed [input_count * data_width-1:0] in_data,
    input  signed [taps * data_width-1:0]        coeffs,
    output signed [input_count * data_width-1:0] out_data
);

    // Extract individual inputs and coefficients
    wire signed [data_width-1:0] x [0:input_count-1];
    wire signed [data_width-1:0] h [0:taps-1];
    
    genvar i;
    generate
        for (i = 0; i < input_count; i = i + 1) begin : unpack_inputs
            assign x[i] = in_data[i*data_width +: data_width];
        end
        for (i = 0; i < taps; i = i + 1) begin : unpack_coeffs
            assign h[taps - 1 - i] = coeffs[i*data_width +: data_width];
        end
    endgenerate

    // Multiplier outputs and adder array
    wire signed [2*data_width-1:0] mult [0:input_count-1][0:taps-1];
    wire signed [2*data_width-1:0] adder [0:input_count-1][0:taps-1];
    
    // Delay registers for the last row's adders
    reg signed [2*data_width-1:0] delay [0:taps-2];

    // Generate multipliers
    genvar row, col;
    generate
        for (row = 0; row < input_count; row = row + 1) begin : mult_rows
            for (col = 0; col < taps; col = col + 1) begin : mult_cols
                assign mult[row][col] = x[row] * h[col];
            end
        end
    endgenerate

    // Generate adder logic (combinational)
    generate
        for (row = 0; row < input_count; row = row + 1) begin : adder_rows
            for (col = 0; col < taps; col = col + 1) begin : adder_cols
                if (col == 0) begin
                    // First column: no adder, just multiplier output
                    assign adder[row][col] = mult[row][col];
                end else begin
                    // Other columns: add from left and above
                    if (row == 0)
                        // First row: add from delay register and current mult
                        assign adder[row][col] = mult[row][col] + delay[col-1];
                    else
                        // Other rows: add from above-left diagonal and current mult
                        assign adder[row][col] = mult[row][col] + adder[row-1][col-1];
                end
            end
        end
    endgenerate

    // Update delay registers from last row
    integer d;
    always @(posedge clk) begin
        for (d = 0; d < taps-1; d = d + 1) begin
            delay[d] <= adder[input_count-1][d];
        end
    end

    // Pack outputs (rightmost column of adders)
    generate
        for (i = 0; i < input_count; i = i + 1) begin : pack_outputs
            assign out_data[i*data_width +: data_width] = adder[i][taps-1][data_width-1:0];
        end
    endgenerate

endmodule