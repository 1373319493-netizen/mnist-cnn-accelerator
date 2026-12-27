module fc_weight_rom (
    input  wire               clk,
    input  wire               rst,
    input  wire               en,

    input  wire [3:0]         class_id,
    input  wire [8:0]         index,

    output reg signed [7:0]   weight,
    output reg signed [31:0]  bias
);

reg signed [7:0]  weight_mem [0:3999];
reg signed [31:0] bias_mem [0:9];

wire [11:0] weight_addr;
assign weight_addr = class_id * 12'd400 + index;

initial begin
    $readmemh("../data/fc_weight.hex", weight_mem);
    $readmemh("../data/fc_bias.hex", bias_mem);
end

always @(posedge clk) begin
    if (rst) begin
        weight <= 8'sd0;
        bias   <= 32'sd0;
    end
    else if (en) begin
        weight <= weight_mem[weight_addr];
        bias   <= bias_mem[class_id];
    end
end

endmodule