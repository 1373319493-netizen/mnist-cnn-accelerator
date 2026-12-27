module Req #(
    parameter integer SHIFT = 16
)(
    input  wire        [31:0] x,
    input  wire        [7:0]  multiplier,

    output wire signed [7:0]  y
);

    wire [39:0] product;
    wire [39:0] rounded;
    wire [39:0] shifted;

    localparam [39:0] ROUNDING = 40'd1 << (SHIFT - 1);

    assign product=x*multiplier;
    assign rounded=product+ ROUNDING;
    assign shifted=rounded>>SHIFT;
    assign y=shifted>40'sd127 ? 8'sd127:shifted;
endmodule
