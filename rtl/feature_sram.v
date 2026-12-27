module feature_sram (
    input  wire               clk,

    // Conv1 Write
    input  wire               write_en,
    input  wire [10:0]        write_addr,
    input  wire signed [7:0]  write_data,

    // Conv2 Read
    input  wire               read_en,
    input  wire [7:0]         read_addr,
    output wire [63:0]        read_data
);

wire [2:0] bank_id;
wire [7:0] bank_addr;
wire [7:0] addr;

assign bank_id   = write_addr[2:0];
assign bank_addr = write_addr[10:3];

assign addr=write_en ? bank_addr:read_addr;

genvar i;

generate
    for (i = 0; i < 8; i = i + 1) begin : bank

        sram #(
        .DATA_WIDTH (8),
        .ADDR_WIDTH (8),
        .DEPTH      (169)
        ) u_sram (
           .clk  (clk),
           .en   (((bank_id == i) && write_en)||read_en),
           .we   ((bank_id == i) && write_en),
           .addr  (addr),
           .din  (write_data),
           .dout (read_data[i*8 +: 8])
        );

    end
endgenerate
endmodule