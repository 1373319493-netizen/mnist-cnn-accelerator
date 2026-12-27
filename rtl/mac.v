module mac (
    input  wire               clk,
    input  wire               rst,
    input  wire               in_valid,
    input  wire               load_bias,

    input  wire signed [7:0]  a,
    input  wire signed [7:0]  b,
    input  wire signed [31:0] bias,

    output reg  signed [31:0] acc
);

    wire signed [15:0] product;
    wire signed [31:0] product_ext;
    wire signed [31:0] sum;

    assign product = a * b;

    assign product_ext = product;

    assign sum = acc + product_ext;

    always @(posedge clk) begin
        if (rst) begin
            acc <= 32'sd0;
        end
        else if (load_bias) begin
            acc <= bias;
        end
        else if (in_valid) begin
            acc <= sum;
        end
    end

endmodule