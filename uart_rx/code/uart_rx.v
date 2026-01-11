/*
# Team ID:          3750
# Theme:            MazeSolver Bot
# Author List:      Rohan Maheshwari , Rakshit Joshi
# Filename:         uart_rx.v
# File Description: UART Receiver: samples serial data, reconstructs 8-bit bytes,
#                   computes parity and pulses rx_complete when a byte is ready.
# Global variables: rx_msg, rx_parity, rx_complete, shift_reg, clk_cnt, bit_cnt, state
*/

module uart_rx(
    input clk_3125,
    input rx,
    output reg [7:0] rx_msg,
    output reg rx_parity,
    output reg rx_complete
    );

// Signals:
// clk_3125 : 3.125 MHz sampling clock
// rx       : async UART RX input
// rx_msg   : received 8-bit data
// rx_parity: computed parity of rx_msg
// rx_complete: one-clock pulse when rx_msg is valid

// initial outputs
initial begin
    rx_msg = 8'b0;
    rx_parity = 1'b0;
    rx_complete = 1'b0;
end
//////////////////DO NOT MAKE ANY CHANGES ABOVE THIS LINE//////////////////

// Timing: 27 clocks per bit; sample at midpoint
localparam integer BAUD_TICKS = 27;
localparam integer MID_TICK   = 13; // midpoint sample

// FSM states: IDLE -> START -> DATA -> PARITY -> STOP
reg [2:0] state;
localparam IDLE   = 3'd0;
localparam START  = 3'd1;
localparam DATA   = 3'd2;
localparam PARITY = 3'd3;
localparam STOP   = 3'd4;

reg [4:0] clk_cnt;      // counts cycles within a bit (0..26)
reg [2:0] bit_cnt;      // data bit index (0..7)
reg [7:0] shift_reg;    // stores sampled data bits


// initialize internal registers
initial begin
    state <= IDLE;
    clk_cnt <= 5'd0;
    bit_cnt <= 3'd0;
    shift_reg <= 8'd0;
end

/*
Purpose:
---
Main UART RX FSM: detect start bit, sample 8 data bits at mid-bit,
wait parity slot, then on stop finalize rx_msg, rx_parity and pulse rx_complete.
*/
always @(posedge clk_3125) begin

    // default: single-clock rx_complete pulse
    rx_complete <= 1'b0;

    case (state)

        // Wait for start bit (line low)
        IDLE: begin
            if (rx == 1'b0) begin
                state <= START;
                clk_cnt <= 5'd0; // start timing
            end
        end

        // Validate start at midpoint, then proceed to DATA
        START: begin
            if (clk_cnt == MID_TICK) begin
                if (rx == 1'b1) begin
                    state <= IDLE;
                end
            end

            if (clk_cnt < BAUD_TICKS - 1) begin
                clk_cnt <= clk_cnt + 5'd1;
            end else begin
                clk_cnt <= 5'd0;
                bit_cnt <= 3'd0;
                state <= DATA;
            end
        end

        // Sample 8 data bits (MSB-first into shift_reg[7 - bit_cnt])
        DATA: begin
            if (clk_cnt == MID_TICK) begin
                shift_reg[7 - bit_cnt] <= rx;
            end

            if (clk_cnt < BAUD_TICKS - 1) begin
                clk_cnt <= clk_cnt + 5'd1;
            end else begin
                clk_cnt <= 5'd0;
                if (bit_cnt < 3'd7) begin
                    bit_cnt <= bit_cnt + 3'd1;
                end else begin
                    state <= PARITY;
                end
            end
        end

        // Wait through parity bit period (parity not explicitly checked here)
        PARITY: begin
            if (clk_cnt < BAUD_TICKS - 1) begin
                clk_cnt <= clk_cnt + 5'd1;
            end else begin
                clk_cnt <= 5'd0;
                state <= STOP;
            end
        end

        // On stop completion, latch outputs and pulse rx_complete
        STOP: begin
            if (clk_cnt < BAUD_TICKS - 2) begin
                clk_cnt <= clk_cnt + 5'd1;
            end else begin
                clk_cnt <= 5'd0;
                
                rx_msg <= shift_reg;
                rx_parity <= ^shift_reg;
                rx_complete <= 1'b1;
                
                state <= IDLE;
            end
        end

        default: begin
            state <= IDLE;
        end
    endcase
end

//////////////////DO NOT MAKE ANY CHANGES BELOW THIS LINE//////////////////
endmodule
