`timescale 1ns/1ps

module mac_tb;

    reg clk;
    reg rst;
    reg in_valid;
    reg load_bias;

    reg signed [7:0] a;
    reg signed [7:0] b;
    reg signed [31:0] bias;

    wire signed [31:0] acc;

    mac uut (
        .clk(clk),
        .rst(rst),
        .in_valid(in_valid),
        .load_bias(load_bias),
        .a(a),
        .b(b),
        .bias(bias),
        .acc(acc)
    );

    initial begin
        clk = 0;
    end

    always #5 clk = ~clk;

    initial begin

        rst = 1;
        in_valid = 0;
        load_bias = 0;
        a = 0;
        b = 0;
        bias = 0;

        @(negedge clk);
        rst = 0;
        load_bias = 1;
        bias = 32'sd10;

        @(negedge clk);
        load_bias = 0;
        in_valid = 1;
        a = 8'sd3;
        b = 8'sd4;

        @(negedge clk);

        @(negedge clk);
        in_valid = 0;

        @(negedge clk);
        in_valid = 1;
        a = -8'sd2;
        b = 8'sd5;

        @(negedge clk);
        rst = 1;
        in_valid = 0;

        @(negedge clk);
        $finish;

    end

    initial begin

      $dumpfile("mac.vcd");

      $dumpvars(0, mac_tb);

      $monitor(
          "Time=%0d ns | rst=%b | valid=%b | load_bias=%b | a=%0d | b=%0d | bias=%0d | product=%0d | sum=%0d | acc=%0d",
          $time, rst, in_valid, load_bias,
          a, b, bias, uut.product, uut.sum, acc
      );

    end

endmodule