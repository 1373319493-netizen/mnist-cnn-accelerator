module Relu (
    input  wire signed [31:0] x,
    output wire signed [31:0] y
);

    assign y=x[31] ? 32'sd0:x;

endmodule
