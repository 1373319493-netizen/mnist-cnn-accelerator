module conv2_controller (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,

    // Address Generator
    input  wire [3:0] count,
    output reg        read_en,

    // Window Buffer
    input  wire       window_valid,

    // Weight ROM
    output reg        rom_en,
    output reg  [3:0] out_channel,
    output reg  [2:0] in_channel,

    // Window Selector
    output reg  [1:0] sel,

    // Conv Datapath
    output reg        load_bias,
    output reg        in_valid,
    output reg        last_channel,
    input  wire       out_valid,

    // Output SRAM
    output reg        write_en,
    output reg  [8:0] write_addr,

    // Status
    output reg        done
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
reg [4:0] window_count;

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
            if (count == 4'd15)
                next_state = WAIT_WINDOW;
        end

        WAIT_WINDOW: begin
            if (window_valid)
                next_state = READ_WEIGHT;
        end

        READ_WEIGHT: begin
           if (in_channel == 3'd0)
                next_state = LOAD_BIAS;
           else
                next_state = COMPUTE;
        end

        LOAD_BIAS: begin
            next_state = COMPUTE;
        end

       COMPUTE: begin
           if ((in_channel == 3'd7) && (sel == 2'd3))
               next_state = WAIT_OUT;
          else
               next_state = READ_WEIGHT;
       end

        WAIT_OUT: begin
            if (out_valid) begin
                if (out_channel == 4'd15) begin
                    if (window_count == 5'd24)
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
       in_channel   <= 3'd0;
       out_channel  <= 4'd0;
       sel          <= 2'd0;
       window_count <= 5'd0;
   end
    else begin
       if (state == COMPUTE) begin
          in_channel <= in_channel + 3'd1;

          if (in_channel == 3'd7)
              sel <= sel + 2'd1;
       end

        if (state == WAIT_OUT && out_valid) begin

            out_channel <= out_channel + 4'd1;

            if (out_channel == 4'd15) begin

                if (window_count == 5'd24)
                    window_count <= 5'd0;
                else
                    window_count <= window_count + 5'd1;

           end
       end
    end
end

always @(*) begin
    read_en      = 1'b0;
    rom_en       = 1'b0;
    load_bias    = 1'b0;
    in_valid     = 1'b0;
    last_channel = 1'b0;
    write_en     = 1'b0;
    done         = 1'b0;

    write_addr = out_channel * 9'd25 + window_count;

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
            last_channel = (in_channel == 3'd7);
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