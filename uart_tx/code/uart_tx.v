// MazeSolver Bot: Task 2B - UART Transmitter
/*
Instructions
-------------------
Students are not allowed to make any changes in the Module declaration.

This file generates a UART Tx data packet to transmit messages based on input data.

Recommended Quartus Version : 20.1
The submitted project file must be 20.1 compatible as evaluation will be done
on Quartus Prime Lite 20.1.

Warning: Compatibility issues will not be entertained.
-------------------
*/

/*
Module UART Transmitter

Input:  clk_3125    - 3125 KHz clock
        parity_type - even(0)/odd(1) parity type
        tx_start    - signal to begin transmission
        data        - 8-bit data to send

Output: tx          - UART transmission line
        tx_done     - message transmitted flag

Baudrate : 115200 bps
*/

/*
# Team ID:           3750
# Theme:             MazeSolver Bot – Task 2B (UART Transmitter)
# Author List:       Rohan Maheshwari, Rakshit Joshi
# Filename:          uart_tx.v
# File Description:  UART transmitter sending: start → 8 data bits (MSB-first) →
#                    parity (even/odd) → stop bit, using 27 clk cycles/bit.
# Global variables:   None
*/

module uart_tx(
    input clk_3125,
    input parity_type, tx_start,
    input [7:0] data,
    output reg tx, tx_done
);

////////////////////////////////////////////////////////////////////////////////
// Signals:
// tx      : UART TX line (idle high)
// tx_done : One-clock pulse indicating frame transmission completed
////////////////////////////////////////////////////////////////////////////////

initial begin
    tx = 1'b1;
    tx_done = 1'b0;
end
//////////////////DO NOT MAKE ANY CHANGES ABOVE THIS LINE//////////////////

// UART timing: 27 system clock cycles per bit (115200 baud @ clk_3125)
localparam integer BAUD_DIV = 27;

// Internal registers
reg        parity_bit = 1'b0;
reg [3:0]  bit_cnt    = 4'd0;  // current bit index (0..10)
reg [4:0]  cycle_cnt  = 5'd0;  // per-bit cycle counter
reg        sending    = 1'b0;

// UART frame construction (LSB-first)
// [0]=start, [1]=data[7], …, [8]=data[0], [9]=parity, [10]=stop
wire [10:0] frame;
assign frame = { 
    1'b1,          // stop
    parity_bit,    // parity
    data[0], data[1], data[2], data[3],
    data[4], data[5], data[6], data[7],
    1'b0           // start
};

always @(posedge clk_3125) begin
    // clear done pulse each cycle
    tx_done = 1'b0;

    // Start new transmission when idle
    if (!sending && tx_start) begin
        parity_bit = (parity_type == 1'b0) ? ^data : ~(^data);

        sending   = 1'b1;
        bit_cnt   = 4'd0;
        cycle_cnt = 5'd0;

        tx = frame[0]; // start bit
    end

    // Active transmission
    else if (sending) begin
        if (cycle_cnt < (BAUD_DIV - 1)) begin

            // Pulse tx_done before last bit finishes (per TB)
            if (bit_cnt == 4'd10 && cycle_cnt == (BAUD_DIV - 2))
                tx_done = 1'b1;

            cycle_cnt = cycle_cnt + 1;
        end
        else begin
            cycle_cnt = 5'd0;

            if (bit_cnt < 4'd10) begin
                bit_cnt = bit_cnt + 1;
                tx = frame[bit_cnt];  // send next bit
            end
            else begin
                sending = 1'b0;
                bit_cnt = 4'd0;
                tx      = 1'b1;       // idle high
            end
        end
    end

    // Idle state
    else begin
        tx = 1'b1;
    end
end

//////////////////DO NOT MAKE ANY CHANGES BELOW THIS LINE//////////////////

endmodule
