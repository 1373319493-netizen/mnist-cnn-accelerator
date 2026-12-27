module Buffer (
    input  wire               clk,
    input  wire               rst,
    input  wire               in_valid,

    input  wire signed [31:0] data_in,

    output reg  signed [31:0] a,
    output reg  signed [31:0] b,
    output reg  signed [31:0] c,
    output reg  signed [31:0] d,

    output reg                out_valid
);

    reg [1:0] count;


    always @(posedge clk) begin
        if (rst) begin
            a <= 32'sd0;
            b <= 32'sd0;
            c <= 32'sd0;
            d <= 32'sd0;
            count<=2'd0;
            out_valid <= 1'b0;
        end
        else if (in_valid) begin
            out_valid <= (count == 2'd3);
            case(count)
              2'd0:a<=data_in;
              2'd1:b<=data_in;
              2'd2:c<=data_in;
              2'd3:d<=data_in;
            endcase
            count <= count + 2'd1;
        end
        else begin
            out_valid <= 1'b0;
        end
    end


endmodule
