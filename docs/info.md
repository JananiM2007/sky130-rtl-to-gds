<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->

## How it works

This project implements a Registered 8-bit Arithmetic Logic Unit (ALU) (`tt_um_jananim2007_alu`) with a synchronous active-low reset (`rst_n`).

To fit two 8-bit operands, control signals, an 8-bit result, and status flags into the Tiny Tapeout pin budget, `ui_in[7:0]` is used as a shared 8-bit data input bus while `uio` handles control and status:

* **Control Mode (`uio_in[1:0]`):**
  * `00`: Hold current state
  * `01`: Load Operand A from `ui_in`
  * `10`: Load Operand B from `ui_in`
  * `11`: Compute ALU operation and latch result + flags
* **Operations (`uio_in[4:2]`):**
  * `000`: ADD (`A + B`)
  * `001`: SUB (`A - B`)
  * `010`: AND (`A & B`)
  * `011`: OR (`A | B`)
  * `100`: XOR (`A ^ B`)
  * `101`: NOT (`~A`)
  * `110`: SHL (Logical shift left by 1)
  * `111`: SHR (Logical shift right by 1)
* **Outputs:**
  * `uo_out[7:0]`: Registered 8-bit result
  * `uio_out[5]`: Zero flag (`1` when result is `0`)
  * `uio_out[6]`: Carry / Shift-out / Borrow flag
  * `uio_out[7]`: Negative flag (MSB of result)

## How to test

1. Pull `rst_n` low for at least one clock cycle, then release it high.
2. Put Operand A on `ui_in[7:0]`, set `uio_in[1:0] = 2'b01`, and pulse `clk`.
3. Put Operand B on `ui_in[7:0]`, set `uio_in[1:0] = 2'b10`, and pulse `clk`.
4. Select the 3-bit opcode on `uio_in[4:2]`, set `uio_in[1:0] = 2'b11`, and pulse `clk`.
5. Read the 8-bit result on `uo_out[7:0]` and the Zero, Carry, and Negative flags on `uio_out[7:5]`.

## External hardware

None required.
