module conv3x3 (
    input  wire               clk,
    input  wire               rst,
    input  wire               in_valid,
    input  wire               load_bias,

    input  wire        [71:0] x_data,
    input  wire        [71:0] w_data,

    input  wire signed [31:0] bias,

    output reg  signed [31:0] acc
);

wire  [143:0] product;
wire  signed [17:0] sum1;
wire  signed [17:0] sum2;
wire  signed [17:0] sum3;
wire  signed [17:0] sum4;
wire  signed [18:0] sum5;
wire  signed [18:0] sum6;
wire  signed [19:0] sum7;
wire  signed [31:0] sum8;
assign sum1=$signed(product[0 +:16])+$signed(product[16 +:16]);
assign sum2=$signed(product[32 +:16])+$signed(product[48 +:16]);
assign sum3=$signed(product[64 +:16])+$signed(product[80 +:16]);
assign sum4=$signed(product[96 +:16])+$signed(product[112 +:16]);
assign sum5=sum1+sum2;
assign sum6=sum3+sum4;
assign sum7=sum5+sum6;
assign sum8=acc+$signed(product[128 +:16])+sum7;


genvar i;

generate
    for (i = 0; i < 9; i = i + 1) begin : gen_mult

       assign product[i*16 +:16]=$signed(x_data[i*8 +:8])*$signed(w_data[i*8 +:8]);
       

    end
endgenerate

    

    always @(posedge clk) begin
        if (rst) begin
            acc <= 32'sd0;
        end
        else if (load_bias) begin
            acc <= bias;
        end
        else if (in_valid) begin
            acc <= sum8;
        end
    end

endmodule