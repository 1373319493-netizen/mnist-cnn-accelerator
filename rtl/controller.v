module controller (
    input  wire        clk,
    input  wire        rst,
    input  wire        start,

    // Address Generator
    input  wire [1:0]  count,
    output reg         read_en,

    // Window Buffer
    input  wire        window_valid,

    // Weight ROM
    output reg         rom_en,
    output reg  [2:0]  rom_addr,

    // Window Selector
    output reg  [1:0]  sel,

    // Conv Datapath
    output reg         load_bias,
    output reg         in_valid,
    output reg         last_channel,
    input  wire        out_valid,

    // Output SRAM
    output reg         write_en,
    output reg  [10:0] write_addr,

    // Status
    output reg         done
);

localparam IDLE        = 3'd0;
localparam READ_WINDOW = 3'd1;
localparam WAIT_WINDOW = 3'd2;
localparam READ_WEIGHT = 3'd3;
localparam LOAD_BIAS   = 3'd4;
localparam COMPUTE     = 3'd5;
localparam WAIT_OUT    = 3'd6;
localparam DONE        = 3'd7;

reg [2:0] state;
reg [2:0] next_state;
reg [7:0] window_count;

always @(posedge clk) begin
    if (rst)
        state <= IDLE;
    else
        state <= next_state;
end

always @(*) begin
    next_state = state;

    case (state)

        IDLE: begin
            if (start)
                next_state = READ_WINDOW;
        end

        READ_WINDOW: begin
            if (count == 2'd3)
                next_state = WAIT_WINDOW;
        end

        WAIT_WINDOW: begin
            if (window_valid)
                next_state = READ_WEIGHT;
        end

        READ_WEIGHT: begin
            next_state = LOAD_BIAS;
        end

        LOAD_BIAS: begin
            next_state = COMPUTE;
        end

        COMPUTE: begin
            if (sel == 2'd3)
                next_state = WAIT_OUT;
            else
                next_state = LOAD_BIAS;
        end

        WAIT_OUT: begin
            if (out_valid) begin
                if (rom_addr == 3'd7) begin
                    if (window_count == 8'd168)
                        next_state = DONE;
                    else
                        next_state = READ_WINDOW;
                end
                else begin
                    next_state = READ_WEIGHT;
                end
            end
        end
        DONE: begin
            next_state = IDLE;
        end

        default: begin
            next_state = IDLE;
        end

    endcase
end

always @(posedge clk) begin
    if (rst) begin
        sel          <= 2'd0;
        rom_addr     <= 3'd0;
        window_count <= 8'd0;
    end
    else begin
        if (state == COMPUTE)
            sel <= sel + 2'd1;

        if (state == WAIT_OUT && out_valid) begin
            rom_addr <= rom_addr + 3'd1;

            if (rom_addr == 3'd7) begin
                if (window_count == 8'd168)
                    window_count <= 8'd0;
                else
                    window_count <= window_count + 8'd1;
            end
        end
    end
end

always @(*) begin
    read_en      = 1'b0;
    rom_en       = 1'b0;
    load_bias    = 1'b0;
    in_valid     = 1'b0;
    last_channel = 1'b1;
    write_en     = 1'b0;
    done         = 1'b0;
    write_addr = {window_count, rom_addr};

    case (state)

        READ_WINDOW: begin
            read_en = 1'b1;
        end

        READ_WEIGHT: begin
            rom_en = 1'b1;
        end

        LOAD_BIAS: begin
            load_bias = 1'b1;
        end

        COMPUTE: begin
            in_valid = 1'b1;
        end

        WAIT_OUT: begin
            write_en = out_valid;
        end

        DONE: begin
            done = 1'b1;
        end

        default: begin
        end
    endcase
end

endmodule