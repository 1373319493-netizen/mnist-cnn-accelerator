module  conv_datapath #(
    parameter integer SHIFT = 16
) (
    input  wire               clk,
    input  wire               rst,
    input  wire               in_valid,
    input  wire               load_bias,
    input  wire               last_channel,

    input  wire        [71:0] x_data,
    input  wire        [71:0] w_data,

    input  wire signed [31:0] bias,
    input wire [7:0] multiplier,

    output wire  signed [7:0] data_out,
    output wire  out_valid
);

wire  signed [31:0] output_conv1;
conv3x3 conv1 (
        .clk(clk),
        .rst(rst),
        .in_valid(in_valid),
        .load_bias(load_bias),
        .x_data(x_data),
        .w_data(w_data),
        .bias(bias),
        .acc(output_conv1)
    );

wire signed [31:0] output_relu;
Relu relu1 (
        .x(output_conv1),
        .y(output_relu)
    );

reg pixel_valid;
reg [7:0] pixel_multiplier, pool_multiplier;
wire pixel_done = in_valid && last_channel && !load_bias;

always @(posedge clk) begin
    if (rst) begin
        pixel_valid <= 1'b0;
        pixel_multiplier <= 8'd0;
        pool_multiplier <= 8'd0;
    end else begin
        pixel_valid <= pixel_done;
        if (pixel_done)
            pixel_multiplier <= multiplier;
        if (pixel_valid)
            pool_multiplier <= pixel_multiplier;
    end
end

wire signed [31:0] pool_a, pool_b, pool_c, pool_d;
wire buffer_valid;

Buffer u_buffer (
    .clk(clk),
    .rst(rst),
    .in_valid(pixel_valid),
    .data_in(output_relu),
    .a(pool_a),
    .b(pool_b),
    .c(pool_c),
    .d(pool_d),
    .out_valid(buffer_valid)
);

wire signed [31:0] pool_out;

Max_Pooling u_pool (
    .a(pool_a),
    .b(pool_b),
    .c(pool_c),
    .d(pool_d),
    .y(pool_out)
);

Req #(.SHIFT(SHIFT)) u_req (
    .x(pool_out),
    .multiplier(pool_multiplier),
    .y(data_out)
);

assign out_valid = buffer_valid;

endmodule
