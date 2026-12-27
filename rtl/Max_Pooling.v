module Max_Pooling (
    input  wire signed [31:0] a,
    input  wire signed [31:0] b,
    input  wire signed [31:0] c,
    input  wire signed [31:0] d,

    output wire signed [31:0] y
);

    wire signed [31:0] max_ab;
    wire signed [31:0] max_cd;
    assign max_ab=a>b ? a:b;
    assign max_cd=c>d ? c:d;
    assign y=max_ab>max_cd ? max_ab:max_cd;



endmodule
