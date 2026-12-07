// ============================================================================
// Module Name: crc3_serial
// Description: Serial 1-bit CRC-3 for Polynomial: x^3 + x^2 + 1 (Mask: 3'b101)
// ============================================================================
`timescale 1ns / 1ps

module crc3_serial #(
    parameter [2:0] POLYNOMIAL = 3'b101, // x^2 and x^0 taps (3'h5)
    parameter [2:0] INIT_VALUE = 3'b000  // Initial seed
)(
    input  wire       clk,
    input  wire       rst_n,      // Active-low asynchronous reset
    input  wire       init,       // Active-high synchronous clear
    input  wire       bit_valid,  // High when data_bit is valid
    input  wire       data_bit,   // 1-bit serial input
    output reg  [2:0] crc_out     // 3-bit flip-flop state [D2, D1, D0]
);

    wire fb;

    // Feedback bit: Top bit (D2) XOR Incoming bit
    assign fb = crc_out[2] ^ data_bit;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            crc_out <= INIT_VALUE;
        end else if (init) begin
            crc_out <= INIT_VALUE;
        end else if (bit_valid) begin
            // Shift left by 1 and conditionally XOR with 3'b101
            crc_out <= {crc_out[1:0], 1'b0} ^ (fb ? POLYNOMIAL : 3'b000);
        end
    end

endmodule