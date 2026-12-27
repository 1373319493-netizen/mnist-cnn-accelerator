module window_buffer (
    input  wire        clk,
    input  wire        rst,
    input  wire        en,
    input  wire [1:0]  count,
    input  wire [31:0] data_in,

    output reg  [31:0] block0,
    output reg  [31:0] block1,
    output reg  [31:0] block2,
    output reg  [31:0] block3,

    output reg         window_valid
);

    reg [1:0] count_d;
    reg       en_d;
    always @(posedge clk) begin
        if (rst) begin
            count_d <= 2'd0;
            en_d <= 1'b0;
            block0<=32'd0;
            block2<=32'd0;
            block3<=32'd0;
            block1<=32'd0;
            window_valid <= 1'b0;
        end
        else begin
            count_d <= count;
            en_d <= en;
            if(en_d) begin
                case (count_d)
                    2'd0: block0 <= data_in;
                    2'd1: block1 <= data_in;
                    2'd2: block2 <= data_in;
                    2'd3: block3 <= data_in;
                endcase
                window_valid<= (count_d == 2'd3);
            end
            else
               window_valid <= 1'b0;
        end

    end

endmodule