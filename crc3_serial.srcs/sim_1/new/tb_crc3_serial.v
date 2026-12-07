// ============================================================================
// Testbench Name: tb_crc3_serial
// Target Module : crc3_serial
// Description   : Clock-by-clock verification for polynomial x^3 + x^2 + 1
//                 Tests message: 100100 (Expected CRC = 3'b001)
// ============================================================================
`timescale 1ns / 1ps

module tb_crc3_serial;

    // -------------------------------------------------------------------------
    // Parameters & Signals
    // -------------------------------------------------------------------------
    parameter CLK_PERIOD = 10; // 100 MHz clock (10 ns period)

    reg        clk;
    reg        rst_n;
    reg        init;
    reg        bit_valid;
    reg        data_bit;
    wire [2:0] crc_out;

    integer pass_count = 0;
    integer fail_count = 0;

    // -------------------------------------------------------------------------
    // Instantiate DUT (Device Under Test)
    // -------------------------------------------------------------------------
    crc3_serial #(
        .POLYNOMIAL(3'b101), // x^2 + 1
        .INIT_VALUE(3'b000)
    ) dut (
        .clk       (clk),
        .rst_n     (rst_n),
        .init      (init),
        .bit_valid (bit_valid),
        .data_bit  (data_bit),
        .crc_out   (crc_out)
    );

    // -------------------------------------------------------------------------
    // Clock Generation (100 MHz)
    // -------------------------------------------------------------------------
    initial begin
        clk = 0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // -------------------------------------------------------------------------
    // Test Vectors
    // -------------------------------------------------------------------------
    // Message: 100100 (6 bits)
    reg [5:0] msg_data = 6'b100100;
    // Expected CRC: 001 (3 bits)
    reg [2:0] exp_crc  = 3'b001;

    integer i;

    initial begin
        // Waveform output for GTKWave / ModelSim / Vivado
        $dumpfile("crc3_serial_waveform.vcd");
        $dumpvars(0, tb_crc3_serial);

        // Initialize inputs
        rst_n     = 0;
        init      = 0;
        bit_valid = 0;
        data_bit  = 0;

        // Apply Asynchronous Reset
        #(CLK_PERIOD * 2);
        rst_n = 1;
        #(CLK_PERIOD);

        $display("\n========================================================================");
        $display("          CRC-3 SERIAL (x^3 + x^2 + 1) MODULE VERIFICATION              ");
        $display("========================================================================");

        // ---------------------------------------------------------------------
        // Test 1: Power-on Reset Check
        // ---------------------------------------------------------------------
        if (crc_out === 3'b000) begin
            $display("[PASS] Reset State: crc_out = 3'b000");
            pass_count = pass_count + 1;
        end else begin
            $display("[FAIL] Reset State: Expected 3'b000, got: %03b", crc_out);
            fail_count = fail_count + 1;
        end

        // ---------------------------------------------------------------------
        // Test 2: Calculate CRC for 6-bit message: 100100 (MSB first)
        // ---------------------------------------------------------------------
        $display("\n--- Test 2: Transmitting 6-bit Message: 100100 ---");
        $display("+---------+-----------+--------------------+----------------+");
        $display("|  Clock  | Input Bit | Feedback (D2 ^ In) | State [D2..D0] |");
        $display("+---------+-----------+--------------------+----------------+");

        for (i = 5; i >= 0; i = i - 1) begin
            // Apply stimulus on negative edge to prevent setup races
            @(negedge clk);
            bit_valid <= 1'b1;
            data_bit  <= msg_data[i];

            // Sample and display right after positive edge
            @(posedge clk);
            #1;
            $display("|  CLK %0d  |     %0b     |     %0b ^ %0b = %0b      |      %03b       |",
                     6 - i,
                     data_bit,
                     dut.crc_out[2], data_bit, dut.fb,
                     crc_out);
        end

        // Stop valid strobe
        @(negedge clk);
        bit_valid <= 1'b0;
        data_bit  <= 1'b0;

        $display("+---------+-----------+--------------------+----------------+");

        // Verify sender calculated CRC
        #(CLK_PERIOD);
        if (crc_out === exp_crc) begin
            $display("[PASS] Calculated CRC matches expected: 3'b001");
            pass_count = pass_count + 1;
        end else begin
            $display("[FAIL] Expected 3'b001, but got: %03b", crc_out);
            fail_count = fail_count + 1;
        end

        // ---------------------------------------------------------------------
        // Test 3: Receiver Loopback Verification (Clean Packet)
        // Stream the 3 calculated CRC bits (0, 0, 1) -> Must reach 3'b000
        // ---------------------------------------------------------------------
        $display("\n--- Test 3: Receiver Check on Clean Packet (Appending CRC: 001) ---");
        for (i = 2; i >= 0; i = i - 1) begin
            @(negedge clk);
            bit_valid <= 1'b1;
            data_bit  <= exp_crc[i];

            @(posedge clk);
            #1;
            $display("  Streaming CRC bit %0b -> Register state: %03b", data_bit, crc_out);
        end

        @(negedge clk);
        bit_valid <= 1'b0;
        data_bit  <= 1'b0;

        #(CLK_PERIOD);
        if (crc_out === 3'b000) begin
            $display("[PASS] Receiver Loopback: Remainder == 3'b000 (Packet Accepted!)");
            pass_count = pass_count + 1;
        end else begin
            $display("[FAIL] Receiver Loopback: Expected 3'b000, got: %03b", crc_out);
            fail_count = fail_count + 1;
        end

        // ---------------------------------------------------------------------
        // Test 4: Receiver Check on Corrupted Packet (Bit Flip Detection)
        // ---------------------------------------------------------------------
        $display("\n--- Test 4: Receiver Check on Corrupted Packet ---");
        // Reset CRC register for new packet
        @(negedge clk);
        init <= 1'b1;
        @(posedge clk);
        init <= 1'b0;

        // Feed original 6 bits
        for (i = 5; i >= 0; i = i - 1) begin
            @(negedge clk);
            bit_valid <= 1'b1;
            data_bit  <= msg_data[i];
            @(posedge clk);
        end

        // Feed corrupted CRC bits: 011 instead of 001
        $display("  Injecting 1-bit error in CRC: sending 3'b011 instead of 3'b001...");
        @(negedge clk); data_bit <= 1'b0; @(posedge clk);
        @(negedge clk); data_bit <= 1'b1; @(posedge clk); // Bit flipped!
        @(negedge clk); data_bit <= 1'b1; @(posedge clk);

        @(negedge clk);
        bit_valid <= 1'b0;
        data_bit  <= 1'b0;

        #(CLK_PERIOD);
        if (crc_out !== 3'b000) begin
            $display("[PASS] Error Detected! Non-zero Remainder: %03b (Packet Rejected!)", crc_out);
            pass_count = pass_count + 1;
        end else begin
            $display("[FAIL] Corruption went undetected!");
            fail_count = fail_count + 1;
        end

        // ---------------------------------------------------------------------
        // Final Summary
        // ---------------------------------------------------------------------
        $display("\n========================================================================");
        $display("                         TEST RESULTS SUMMARY                           ");
        $display("========================================================================");
        $display("  Total Tests Passed: %0d", pass_count);
        $display("  Total Tests Failed: %0d", fail_count);
        if (fail_count == 0) begin
            $display("  STATUS: >> ALL TESTS PASSED SUCCESSFULLY! <<");
        end else begin
            $display("  STATUS: >> SOME TESTS FAILED! <<");
        end
        $display("========================================================================\n");

        $finish;
    end

endmodule