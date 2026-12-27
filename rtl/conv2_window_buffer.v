module conv2_window_buffer (
    input  wire        clk,
    input  wire        rst,
    input  wire        en,

    input  wire [3:0]  count,
    input  wire [63:0] data_in,

    input  wire [2:0]  in_channel,

    output wire [31:0] block0,
    output wire [31:0] block1,
    output wire [31:0] block2,
    output wire [31:0] block3,

    output reg         window_valid
);

reg [63:0] window_mem [0:15];
reg [3:0] count_d;
reg       en_d;

always @(posedge clk) begin
    if (rst) begin
        count_d      <= 4'd0;
        en_d         <= 1'b0;
        window_valid <= 1'b0;
    end
    else begin
        count_d <= count;
        en_d    <= en;

        if (en_d) begin
            window_mem[count_d] <= data_in;
            window_valid <= (count_d == 4'd15);
        end
        else begin
            window_valid <= 1'b0;
        end
    end
end

wire [7:0] pixel [0:15];

genvar i;

generate
    for (i = 0; i < 16; i = i + 1) begin : gen_pixel
        assign pixel[i] = window_mem[i][in_channel*8 +: 8];
    end
endgenerate

assign block0 = {pixel[5],  pixel[4],  pixel[1],  pixel[0]};
assign block1 = {pixel[7],  pixel[6],  pixel[3],  pixel[2]};
assign block2 = {pixel[13], pixel[12], pixel[9],  pixel[8]};
assign block3 = {pixel[15], pixel[14], pixel[11], pixel[10]};

endmodule