module conv2_weight_rom (
    input  wire               clk,
    input  wire               rst,
    input  wire               en,

    input  wire [3:0]         out_channel,
    input  wire [2:0]         in_channel,

    output reg  [71:0]        w_data,
    output reg  signed [31:0] bias
);

reg [71:0] weight_mem [0:127];
reg signed [31:0] bias_mem [0:15];
wire [6:0] weight_addr;

assign weight_addr = {out_channel, in_channel};

initial begin
    $readmemh("../data/conv2_weight.hex", weight_mem);
    $readmemh("../data/conv2_bias.hex", bias_mem);
end

always @(posedge clk) begin
    if (rst) begin
        w_data <= 72'd0;
        bias   <= 32'sd0;
    end
    else if (en) begin
        w_data <= weight_mem[weight_addr];
        bias   <= bias_mem[out_channel];
    end
end

endmodule
