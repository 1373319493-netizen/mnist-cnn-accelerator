module conv2_top (
    input  wire clk, rst, start,
    output wire feature_en,
    output wire [7:0] feature_addr,
    input  wire [63:0] feature_data,
    input  wire result_en,
    input  wire [8:0] result_addr,
    output wire signed [7:0] result_data,
    output wire done
);
    wire [3:0] count, out_channel;
    wire [2:0] in_channel;
    wire [1:0] sel;
    wire window_valid, rom_en, load_bias, in_valid, last_channel, out_valid;
    wire write_en;
    wire [8:0] write_addr;
    wire [31:0] block0, block1, block2, block3;
    wire [71:0] x_data, w_data;
    wire signed [31:0] bias;
    wire signed [7:0] data_out;

    conv2_controller u_controller (
        .clk(clk), .rst(rst), .start(start), .done(done),
        .count(count), .read_en(feature_en), .window_valid(window_valid),
        .rom_en(rom_en), .out_channel(out_channel), .in_channel(in_channel),
        .sel(sel), .load_bias(load_bias), .in_valid(in_valid),
        .last_channel(last_channel), .out_valid(out_valid),
        .write_en(write_en), .write_addr(write_addr)
    );

    conv2_addr_gen u_addr (
        .clk(clk), .rst(rst), .en(feature_en), .addr(feature_addr),
        .count(count), .done()
    );

    conv2_window_buffer u_window (
        .clk(clk), .rst(rst), .en(feature_en), .count(count),
        .data_in(feature_data), .in_channel(in_channel),
        .block0(block0), .block1(block1), .block2(block2), .block3(block3),
        .window_valid(window_valid)
    );

    window_selector u_selector (
        .block0(block0), .block1(block1), .block2(block2), .block3(block3),
        .sel(sel), .x_data(x_data)
    );

    conv2_weight_rom u_rom (
        .clk(clk), .rst(rst), .en(rom_en),
        .out_channel(out_channel), .in_channel(in_channel),
        .w_data(w_data), .bias(bias)
    );

    conv_datapath #(.SHIFT(16)) u_datapath (
        .clk(clk), .rst(rst), .load_bias(load_bias), .in_valid(in_valid),
        .last_channel(last_channel), .x_data(x_data), .w_data(w_data),
        .bias(bias), .multiplier(8'd102), .data_out(data_out), .out_valid(out_valid)
    );

    // Address = channel * 25 + window. FC reads this in ascending order.
    sram #(.DATA_WIDTH(8), .ADDR_WIDTH(9), .DEPTH(400)) u_output_sram (
        .clk(clk), .en(write_en || result_en), .we(write_en),
        .addr(write_en ? write_addr : result_addr),
        .din(data_out), .dout(result_data)
    );
endmodule
