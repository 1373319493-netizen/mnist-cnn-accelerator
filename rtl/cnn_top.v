module cnn_top (
    input  wire        clk,
    input  wire        rst,
    input  wire        start,

    // Input Image
    input  wire        image_we,
    input  wire [7:0]  image_addr,
    input  wire [31:0] image_data,

    // Prediction
    output wire [3:0]  prediction,
    output wire        prediction_valid,

    // Status
    output reg         busy
);

wire conv1_done;
wire conv2_done;
wire feature_en;
wire fcread_en;
wire fc_done;
wire [8:0] fcread_addr;
wire [7:0] feature_addr;
wire [63:0] feature_data;
wire [3:0] class_id;
wire signed [7:0] conv2_data;
wire signed [31:0] score;

always @(posedge clk) begin
    if (rst)
        busy <= 1'b0;
    else if (prediction_valid)
        busy <= 1'b0;
    else if (start && !busy && !image_we)
        busy <= 1'b1;
end

conv1_top  conv1(
    .clk     (clk),
    .rst     (rst),
    .start(start && !busy && !image_we),

    // Input SRAM
    .image_we(image_we && !busy),
    .image_addr     (image_addr),
    .image_data     (image_data),

    // Output SRAM
    .result_en (feature_en),
    .result_addr (feature_addr),
    .result_data (feature_data),

    // Status
    .done(conv1_done)
);

conv2_top  conv2(
    .clk(clk), .rst(rst), .start(conv1_done),
    .feature_en   (feature_en),
    .feature_addr  (feature_addr),
    .feature_data(feature_data),
    .result_en (fcread_en),
    .result_addr(fcread_addr),
    .result_data(conv2_data),
    .done(conv2_done)
);

fc_top  fc(
    .clk     (clk),
    .rst     (rst),
    .start   (conv2_done),

    // Conv2 Output SRAM
    .read_en(fcread_en),
    .read_addr(fcread_addr),
    .read_data(conv2_data),

    // FC Output
    .score_valid(fc_done),
    .class_id (class_id),
    .score(score),

    .done()
);

argmax   argmax(
    .clk     (clk),
    .rst     (rst),

    .score_valid (fc_done),
    .class_id (class_id),
    .score(score),

    .prediction(prediction),
    .prediction_valid(prediction_valid)
);

endmodule