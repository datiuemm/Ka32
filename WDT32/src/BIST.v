`default_nettype none

module BIST (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start_BIST,
    
    input  wire        tick,
    input  wire        WDTTO,
    
    output reg         bist_WDTEN,
    output reg  [31:0] bist_WDTLOAD,
    output reg         bist_done,
    output reg         bist_pass
);

    reg [2:0] state;
    
    localparam IDLE  = 3'd0;
    localparam START = 3'd1;
    localparam WAIT  = 3'd2;
    localparam DONE  = 3'd3;
    
    reg [3:0] tick_counter;
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state        <= IDLE;
            bist_WDTEN   <= 1'b0;
            bist_WDTLOAD <= 32'd3;
            bist_done    <= 1'b0;
            bist_pass    <= 1'b0;
            tick_counter <= 4'd0;
        end else begin
            case (state)
                IDLE: begin
                    bist_done <= 1'b0;
                    bist_pass <= 1'b0;
                    bist_WDTLOAD <= 32'd3;
                    if (start_BIST) begin
                        state        <= START;
                        bist_WDTEN   <= 1'b0;
                        tick_counter <= 4'd0;
                    end else begin
                        bist_WDTEN <= 1'b0;
                    end
                end
                
                START: begin
                    if (tick) begin
                        state        <= WAIT;
                        bist_WDTEN   <= 1'b1;
                    end
                end
                
                WAIT: begin
                    if (tick) begin
                        tick_counter <= tick_counter + 1'b1;
                    end
                    
                    if (WDTTO) begin
                        state     <= DONE;
                        bist_done <= 1'b1;
                        if (tick_counter >= 1 && tick_counter <= 5)
                            bist_pass <= 1'b1;
                        else
                            bist_pass <= 1'b0;
                    end else if (tick_counter > 4'd10) begin
                        state     <= DONE;
                        bist_done <= 1'b1;
                        bist_pass <= 1'b0;
                    end
                end
                
                DONE: begin
                    if (!start_BIST) begin
                        state <= IDLE;
                    end
                end
                
                default: state <= IDLE;
            endcase
        end
    end

endmodule