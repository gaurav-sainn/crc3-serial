# CRC-3 Serial

## Overview
This project implements a serial CRC shift-register update. It accepts one data bit per enabled clock edge and updates a 3-bit state register.

## RTL architecture
- `crc3_serial.v` — parameterized 3-bit serial CRC logic.
- `tb_crc3_serial.v` — clock-by-clock testbench for a six-bit message, loopback, and a corrupted CRC example.

### Interface
| Signal | Direction | Width | Description |
|---|---|---:|---|
| `clk` | Input | 1 | Clock |
| `rst_n` | Input | 1 | Asynchronous active-low reset |
| `init` | Input | 1 | Synchronous reload of `INIT_VALUE` |
| `bit_valid` | Input | 1 | Enables one serial-bit update |
| `data_bit` | Input | 1 | Serial input bit |
| `crc_out` | Output | 3 | Current CRC shift-register state |

## Working principle
The feedback bit is `crc_out[2] XOR data_bit`. When `bit_valid` is high, the register shifts left by one position and conditionally XORs the configurable 3-bit polynomial mask. The default parameters are `POLYNOMIAL = 3'b101` and `INIT_VALUE = 3'b000`. Reset and `init` reload the seed; `init` takes priority over data processing.

## Supplied test sequence
The testbench uses a 10 ns clock period and sends message `6'b100100`, MSB first. It expects CRC `3'b001`. It then streams the expected CRC bits and checks for a zero remainder. Finally, it resets the CRC state and injects a different CRC sequence (`3'b011`) to check that the resulting remainder is non-zero.

The testbench also prints the feedback calculation and state on each input-bit clock. Its comments describe the polynomial in more than one way; check the polynomial convention and bit ordering against the intended protocol before using the result outside this example.

## Run the simulation
Compile `crc3_serial.v` and `tb_crc3_serial.v`, select `tb_crc3_serial` as the simulation top, and run the simulation.

## Scope and limitations
The supplied test is a small demonstration vector, not a complete CRC-3 protocol implementation. No independent reference model or broad vector suite is included.

## Future improvements
- Document the exact generator polynomial, bit ordering, initialization, and final-residue convention in one consistent specification.
- Add exhaustive tests for all short messages and randomized longer messages.
- Add assertions for reset, enable gating, and stable state when `bit_valid` is low.
