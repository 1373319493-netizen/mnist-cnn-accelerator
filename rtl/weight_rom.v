module weight_rom (
    input  wire               clk,
    input  wire               en,
    input  wire [2:0]         addr,
    input wire                rst,

    output reg [71:0]        w_data,
    output reg signed [31:0] bias
);

    reg [103:0] mem [0:7];


    initial begin
        $readmemh("../data/conv1_weight.hex", mem);
    end

    always @(posedge clk) begin
        if (rst) begin
            w_data<= 72'd0;
            bias<=32'd0;
        end
        else if(en) begin
            w_data<=mem[addr][71:0];
            bias<=mem[addr][103:72];
        end
    end

endmodule