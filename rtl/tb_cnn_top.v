`timescale 1ns/1ps

module tb_cnn_top;

    reg clk;
    reg rst;
    reg start;

    // Input Image
    reg        image_we;
    reg [7:0]  image_addr;
    reg [31:0] image_data;

    // Prediction
    wire [3:0] prediction;
    wire       prediction_valid;
    wire       busy;

    // Image Memory
    reg [31:0] image_mem [0:195];

    integer i;
    integer cycle_count;

    cnn_top dut (
    .clk              (clk),
    .rst              (rst),
    .start            (start),

    .image_we         (image_we),
    .image_addr       (image_addr),
    .image_data       (image_data),

    .prediction       (prediction),
    .prediction_valid (prediction_valid),

    .busy             (busy)
);

initial begin
    $dumpfile("cnn.vcd");
    $dumpvars(0, tb_cnn_top);
end

initial begin
    clk = 0;
    forever #5 clk = ~clk;
end

initial begin
    rst         = 1'b1;
    start       = 1'b0;
    image_we    = 1'b0;
    image_addr  = 8'd0;
    image_data  = 32'd0;
    cycle_count = 0;

    repeat (2) @(posedge clk);
    @(negedge clk);

    rst = 1'b0;



    $readmemh("../data/image.hex", image_mem);

    image_we = 1'b1;

    for (i = 0; i < 196; i = i + 1) begin
        image_addr = i;
        image_data = image_mem[i];
        @(negedge clk);
    end

    image_we = 1'b0;

    $display("Image loading finished!");

    start = 1'b1;

    @(negedge clk);
    start = 1'b0;

    $display("CNN started!");

    cycle_count = 0;

    while (prediction_valid !== 1'b1) begin
        @(negedge clk);
        cycle_count = cycle_count + 1;
    end

    $display("CNN inference finished!");
    $display("Prediction: %0d", prediction);
    $display("Total cycles: %0d", cycle_count);
    $display("Latency: %0d ns", cycle_count * 10);
    
    // Keep the falling edges of prediction_valid and busy in the waveform.
    repeat (3) @(negedge clk);
    $finish;
end



endmodule
