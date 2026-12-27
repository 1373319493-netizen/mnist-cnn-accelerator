module fc_top (
    input  wire               clk,
    input  wire               rst,
    input  wire               start,

    // Conv2 Output SRAM
    output wire               read_en,
    output wire [8:0]         read_addr,
    input  wire signed [7:0]  read_data,

    // FC Output
    output wire               score_valid,
    output wire [3:0]         class_id,
    output wire signed [31:0] score,

    output wire               done
);

// Controller
wire rom_en;
wire load_bias;
wire in_valid;

// Weight ROM
wire signed [7:0]  weight;
wire signed [31:0] bias;

fc_controller u_controller (
    .clk         (clk),
    .rst         (rst),
    .start       (start),

    .read_en     (read_en),
    .read_addr   (read_addr),

    .rom_en      (rom_en),
    .class_id    (class_id),

    .load_bias   (load_bias),
    .in_valid    (in_valid),

    .score_valid (score_valid),
    .done        (done)
);

fc_weight_rom u_weight_rom (
    .clk      (clk),
    .rst      (rst),
    .en       (rom_en),

    .class_id (class_id),
    .index    (read_addr),

    .weight   (weight),
    .bias     (bias)
);

mac u_mac (
    .clk       (clk),
    .rst       (rst),

    .in_valid  (in_valid),
    .load_bias (load_bias),

    .a         (read_data),
    .b         (weight),
    .bias      (bias),

    .acc       (score)
);

endmodule