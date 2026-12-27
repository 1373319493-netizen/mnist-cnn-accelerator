module argmax (
    input  wire               clk,
    input  wire               rst,

    input  wire               score_valid,
    input  wire [3:0]         class_id,
    input  wire signed [31:0] score,

    output reg  [3:0]         prediction,
    output reg                prediction_valid
);

reg signed [31:0] max_score;

always @(posedge clk) begin
    if (rst) begin
        max_score        <= 32'sd0;
        prediction       <= 4'd0;
        prediction_valid <= 1'b0;
    end
    else begin
        prediction_valid <= 1'b0;

        if (score_valid) begin

            if (class_id == 4'd0 || score > max_score) begin
                max_score  <= score;
                prediction <= class_id;
            end

            if (class_id == 4'd9)
                prediction_valid <= 1'b1;

        end
    end
end

endmodule