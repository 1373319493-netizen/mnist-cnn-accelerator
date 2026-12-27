module addr_gen (
    input  wire       clk,
    input  wire       rst,
    input  wire       en,
    input  wire [7:0] addr0,

    output reg  [7:0] addr,
    output reg  [1:0] count,
    output reg        done
);  

reg [3:0] row;
reg [3:0] col;


  always @(*) begin
    case (count)
      2'd0:addr=addr0+col+row*14;
      2'd1:addr=addr0+col+row*14+1;
      2'd2:addr=addr0+col+row*14+14;
      2'd3:addr=addr0+col+row*14+15;
    endcase
  end
  always @(posedge clk) begin
        if (rst) begin
            row <= 4'sd0;
            col <= 4'sd0;
            count<= 2'sd0;
            done<=1'b0;
        end
        else if (en) begin
            done <= (count == 2'd3);
            count<=count+2'd1;
           if (count == 2'd3) begin
              if (col == 4'd12) begin
                  col <= 4'd0;
                  if (row == 4'd12)
                     row <= 4'd0;
                  else
                      row <= row + 4'd1;
               end
              else begin
                 col <= col + 4'd1;
              end
           end
        end
         else 
            done<=1'b0;
    end
endmodule
