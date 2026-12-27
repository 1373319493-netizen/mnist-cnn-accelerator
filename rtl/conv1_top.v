module conv1_top (
    input  wire        clk,
    input  wire        rst,
    input  wire        start,

    // Input SRAM
    input  wire        image_we,
    input  wire [7:0]  image_addr,
    input  wire [31:0] image_data,

    // Read all eight channels at one spatial address (0..168).
    input  wire        result_en,
    input  wire [7:0]  result_addr,
    output wire [63:0] result_data,

    // Status
    output wire        done
);

// Address Generator
wire [7:0] read_addr;
wire [1:0] count;
wire       read_en;

// Input SRAM
wire        input_sram_en;
wire [7:0]  input_sram_addr;
wire [31:0] input_sram_data;

// Window Buffer
wire [31:0] block0;
wire [31:0] block1;
wire [31:0] block2;
wire [31:0] block3;
wire        window_valid;

// Window Selector
wire [1:0]  sel;
wire [71:0] x_data;

// Weight ROM
wire               rom_en;
wire [2:0]         rom_addr;
wire [71:0]        w_data;
wire signed [31:0] bias;

// Conv Datapath
wire              load_bias;
wire              in_valid;
wire              last_channel;
wire              out_valid;
wire signed [7:0] data_out;

// Output SRAM
wire        write_en;
wire [10:0] write_addr;

controller u_controller (
    .clk           (clk),
    .rst           (rst),
    .start         (start),

    .count         (count),
    .read_en       (read_en),

    .window_valid  (window_valid),

    .rom_en        (rom_en),
    .rom_addr      (rom_addr),

    .sel           (sel),

    .load_bias     (load_bias),
    .in_valid      (in_valid),
    .last_channel  (last_channel),
    .out_valid     (out_valid),

    .write_en      (write_en),
    .write_addr    (write_addr),

    .done          (done)
);

addr_gen u_addr_gen (
    .clk    (clk),
    .rst    (rst),
    .en     (read_en),
    .addr0  (8'd0),

    .addr   (read_addr),
    .count  (count),
    .done   ()
);

assign input_sram_addr = image_we ? image_addr : read_addr;
assign input_sram_en   = image_we || read_en;

sram #(
    .DATA_WIDTH (32),
    .ADDR_WIDTH (8),
    .DEPTH      (196)
) u_input_sram (
    .clk  (clk),
    .en   (input_sram_en),
    .we   (image_we),
    .addr (input_sram_addr),
    .din  (image_data),
    .dout (input_sram_data)
);

window_buffer u_window_buffer (
    .clk          (clk),
    .rst          (rst),
    .en           (read_en),
    .count        (count),
    .data_in      (input_sram_data),

    .block0       (block0),
    .block1       (block1),
    .block2       (block2),
    .block3       (block3),

    .window_valid (window_valid)
);

window_selector u_window_selector (
    .block0 (block0),
    .block1 (block1),
    .block2 (block2),
    .block3 (block3),

    .sel    (sel),

    .x_data (x_data)
);

weight_rom u_weight_rom (
    .clk    (clk),
    .rst    (rst),
    .en     (rom_en),
    .addr   (rom_addr),

    .w_data (w_data),
    .bias   (bias)
);

conv_datapath #(
    .SHIFT (16)
) u_conv_datapath (
    .clk          (clk),
    .rst          (rst),

    .in_valid     (in_valid),
    .load_bias    (load_bias),
    .last_channel (last_channel),

    .x_data       (x_data),
    .w_data       (w_data),
    .bias         (bias),
    .multiplier   (8'd138),

    .data_out     (data_out),
    .out_valid    (out_valid)
);

feature_sram u_feature_sram (
    .clk        (clk),

    // Conv1 Write
    .write_en   (write_en),
    .write_addr (write_addr),
    .write_data (data_out),

    // Read
    .read_en    (result_en),
    .read_addr  (result_addr),
    .read_data  (result_data)
);

endmodule
