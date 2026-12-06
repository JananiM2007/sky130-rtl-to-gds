# Week 1 — Registered 8-bit ALU (`tt_um_jananim2007_alu`)

## Overview
A synchronous, registered 8-bit Arithmetic Logic Unit (ALU) targeting the SKY130 PDK via Tiny Tapeout and LibreLane. It supports 8 arithmetic, bitwise, and shift operations with a synchronous active-low reset (`rst_n`) and registered Zero, Carry, and Negative status flags.

## Pinout

| Pin | Direction | Signal Name | Description |
| :--- | :--- | :--- | :--- |
| `ui_in[7:0]` | Input | `DATA_IN[7:0]` | Shared 8-bit input bus for loading Operand A or Operand B |
| `uo_out[7:0]` | Output | `RESULT[7:0]` | Registered 8-bit ALU output |
| `uio_in[1:0]` | Input | `MODE[1:0]` | Control mode: `00` Hold, `01` Load A, `10` Load B, `11` Compute |
| `uio_in[4:2]` | Input | `OPCODE[2:0]` | 3-bit ALU operation select |
| `uio_out[5]` | Output | `FLAG_ZERO` | High (`1`) when `RESULT == 8'h00` |
| `uio_out[6]` | Output | `FLAG_CARRY` | Carry-out (ADD), borrow (SUB), or shifted-out bit (SHL/SHR) |
| `uio_out[7]` | Output | `FLAG_NEG` | Negative flag (`RESULT[7]`) |
| `uio_oe[7:0]` | Output | `8'b1110_0000` | Configures `uio[7:5]` as outputs and `uio[4:0]` as inputs |
| `clk` | Input | `clk` | System clock (50 MHz target in `info.yaml`) |
| `rst_n` | Input | `rst_n` | Synchronous active-low reset (clears `reg_a`, `reg_b`, `result`, and flags) |

### Opcode Map (`uio_in[4:2]`)

| Opcode | Operation | Expression |
| :--- | :--- | :--- |
| `000` | `ADD` | `A + B` |
| `001` | `SUB` | `A - B` |
| `010` | `AND` | `A & B` |
| `011` | `OR` | `A \| B` |
| `100` | `XOR` | `A ^ B` |
| `101` | `NOT` | `~A` |
| `110` | `SHL` | `{A[7], A[6:0], 1'b0}` |
| `111` | `SHR` | `{A[0], 1'b0, A[7:1]}` |

## Verification (`test/test.py`)
The cocotb testbench instantiates `tt_um_jananim2007_alu` via `test/tb.v`, applies a 10-cycle active-low reset, and runs a helper (`run_alu`) that loads Operand A, loads Operand B, triggers Compute, and holds for one cycle before checking `uo_out` and the 3 flags `{N, C, Z}` on `uio_out[7:5]`:

| # | Test Case | Inputs (`A`, `B`, Opcode) | Expected Result | Expected Flags (`N C Z`) | What It Verifies |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | Basic ADD | `20`, `30`, `000` | `50` | `000` | Standard addition without overflow |
| 2 | ADD with Carry | `200`, `100`, `000` | `44` | `010` | 8-bit wrap-around and Carry flag assertion |
| 3 | SUB to Zero | `25`, `25`, `001` | `0` | `001` | Subtraction equality and Zero flag assertion |
| 4 | SUB Underflow | `20`, `30`, `001` | `246` (`0xF6`) | `110` | Two's-complement underflow, Negative and Borrow/Carry flags |
| 5 | Bitwise AND | `0xAA`, `0x0F`, `010` | `0x0A` | `000` | Masking logic with no flags set |
| 6 | Bitwise OR | `0xA0`, `0x05`, `011` | `0xA5` | `100` | Bitwise union and Negative flag (MSB = 1) |
| 7 | Bitwise XOR | `0xFF`, `0x0F`, `100` | `0xF0` | `100` | Bit inversion via XOR and Negative flag |
| 8 | Bitwise NOT | `0x0F`, `0x00`, `101` | `0xF0` | `100` | Unary complement on Operand A |
| 9 | Shift Left (SHL) | `0x81`, `0x00`, `110` | `0x02` | `010` | Left shift by 1 and MSB captured in Carry flag |
| 10 | Shift Right (SHR) | `0x81`, `0x00`, `111` | `0x40` | `010` | Right shift by 1 and LSB captured in Carry flag |

## GitHub Actions Status
- `test`: Passed (all 10 cocotb assertions verified)
- `docs`: Passed (datasheet generated from `info.yaml` and `docs/info.md`)
- `gds`: Passed (SKY130 synthesis, place-and-route, and 3D GDS render deployed to GitHub Pages)
