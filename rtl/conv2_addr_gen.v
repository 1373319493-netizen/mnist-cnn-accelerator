module conv2_addr_gen (
    input  wire       clk,
    input  wire       rst,
    input  wire       en,

    output reg  [7:0] addr,
    output reg  [3:0] count,
    output reg        done
);

reg [3:0] row;
reg [3:0] col;

always @(*) begin
    addr = (row + count[3:2]) * 13 + (col + count[1:0]);
end

always @(posedge clk) begin
    if (rst) begin
        row   <= 4'd0;
        col   <= 4'd0;
        count <= 4'd0;
        done  <= 1'b0;
    end

    else if (en) begin
        done  <= (count == 4'd15);
        count <= count + 4'd1;

        if (count == 4'd15) begin

            if (col == 4'd8) begin
                col <= 4'd0;

                if (row == 4'd8)
                    row <= 4'd0;
                else
                    row <= row + 4'd2;
            end

            else begin
                col <= col + 4'd2;
            end

        end
    end

    else begin
        done <= 1'b0;
    end
end

endmodule