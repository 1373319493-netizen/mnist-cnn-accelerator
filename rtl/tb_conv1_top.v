`timescale 1ns/1ps

module tb_conv1_top;

    reg clk;
    reg rst;
    reg start;

    // Input SRAM
    reg        image_we;
    reg [7:0]  image_addr;
    reg [31:0] image_data;

    // Output SRAM
    reg         result_en;
    reg  [7:0]  result_addr;
    wire [63:0] result_data;

    wire done;

    reg [31:0] image_mem [0:195];
    reg signed [7:0] result_mem [0:1351];
    integer i, bank;

    conv1_top dut (
    .clk         (clk),
    .rst         (rst),
    .start       (start),

    .image_we    (image_we),
    .image_addr  (image_addr),
    .image_data  (image_data),

    .result_en   (result_en),
    .result_addr (result_addr),
    .result_data (result_data),

    .done        (done)
);

initial begin
    clk = 0;
    forever #5 clk = ~clk;
end

initial begin
    rst         = 1;
    start       = 0;
    image_we    = 0;
    image_addr  = 0;
    image_data  = 0;
    result_en   = 0;
    result_addr = 0;

    $readmemh("../data/image.hex", image_mem);

    #20;
    rst = 0;

    for (i = 0; i < 196; i = i + 1) begin
        @(negedge clk);
        image_we   = 1'b1;
        image_addr = i;
        image_data = image_mem[i];
    end

    @(negedge clk);
    image_we = 1'b0;
    start = 1'b1;
    @(negedge clk);
    start = 1'b0;

    wait (done == 1'b1);
    $display("Conv1 calculation finished!");

    @(negedge clk);
    result_en = 1'b1;

    for (i = 0; i < 169; i = i + 1) begin
        result_addr = i[7:0];
        @(negedge clk);
        // Preserve the original byte order: position first, then channels 0..7.
        for (bank = 0; bank < 8; bank = bank + 1)
            result_mem[i*8 + bank] = result_data[bank*8 +: 8];
    end

    result_en = 1'b0;

    $writememh("../data/conv1_result.hex", result_mem);

    $display("Conv1 results saved!");

    $finish;

    
end

endmodule
