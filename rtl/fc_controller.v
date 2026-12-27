module fc_controller (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,

    // Conv2 Output SRAM
    output reg        read_en,
    output reg  [8:0] read_addr,

    // FC Weight ROM
    output reg        rom_en,
    output reg  [3:0] class_id,

    // MAC
    output reg        load_bias,
    output reg        in_valid,

    // FC Output
    output reg        score_valid,
    output reg        done
);

localparam IDLE         = 3'd0;
localparam READ_DATA    = 3'd1;
localparam LOAD_BIAS    = 3'd2;
localparam COMPUTE      = 3'd3;
localparam OUTPUT_SCORE = 3'd4;
localparam DONE         = 3'd5;

reg [2:0] state;
reg [2:0] next_state;
reg [8:0] index;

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
                next_state = READ_DATA;
        end

        READ_DATA: next_state = LOAD_BIAS;

        LOAD_BIAS: next_state = COMPUTE;

        COMPUTE: begin
            if (index == 9'd399)
                next_state = OUTPUT_SCORE;
        end

        OUTPUT_SCORE: begin
            if (class_id == 4'd9)
                next_state = DONE;
            else
                next_state = READ_DATA;
        end

        DONE: next_state = IDLE;

        default: next_state = IDLE;
    endcase
end

always @(posedge clk) begin
    if (rst) begin
        index    <= 9'd0;
        class_id <= 4'd0;
    end
    else begin
        if (state == COMPUTE) begin
            if (index == 9'd399)
                index <= 9'd0;
            else
                index <= index + 9'd1;
        end

        if (state == OUTPUT_SCORE) begin
            if (class_id == 4'd9)
                class_id <= 4'd0;
            else
                class_id <= class_id + 4'd1;
        end
    end
end

always @(*) begin
    read_en     = 1'b0;
    read_addr   = 9'd0;
    rom_en      = 1'b0;
    load_bias   = 1'b0;
    in_valid    = 1'b0;
    score_valid = 1'b0;
    done        = 1'b0;

    case (state)
        READ_DATA: begin
            read_en = 1'b1;
            rom_en  = 1'b1;
        end

        LOAD_BIAS: load_bias = 1'b1;

        COMPUTE: begin
            in_valid = 1'b1;
            if (index < 9'd399) begin
                read_en   = 1'b1;
                rom_en    = 1'b1;
                read_addr = index + 9'd1;
            end
        end

        OUTPUT_SCORE: score_valid = 1'b1;
        
        DONE: done = 1'b1;
        default: begin end
    endcase
end

endmodule
