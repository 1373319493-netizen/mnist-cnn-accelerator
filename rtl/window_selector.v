module window_selector (
    input  wire [31:0] block0,
    input  wire [31:0] block1,
    input  wire [31:0] block2,
    input  wire [31:0] block3,

    input  wire [1:0]  sel,

    output reg  [71:0] x_data
);

always @(*) begin
    case (sel)
        2'd0: begin
            x_data = {block3[7:0],block2[15:0],block1[23:16], block0[31:16],block1[7:0],block0[15:0]};
        end
        2'd1: begin
            x_data = {block3[15:0], block2[15:8],block1[31:16],block0[31:24],block1[15:0],block0[15:8]};
        end
        2'd2: begin
            x_data = {block3[23:16], block2[31:16],block3[7:0], block2[15:0],block1[23:16], block0[31:16]};
        end
        2'd3: begin
            x_data = {block3[31:16], block2[31:24],block3[15:0], block2[15:8], block1[31:16], block0[31:24]};
        end

        default: x_data = 72'd0;

    endcase
end

endmodule