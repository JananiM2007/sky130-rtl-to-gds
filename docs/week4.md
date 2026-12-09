# Week 4 — Gate-Level Sign-Off & Final Report (`tt_um_jananim2007_alu`)

## Project Overview
`tt_um_jananim2007_alu` is a **pipelined, registered 8-bit Arithmetic Logic Unit (ALU)** designed in synthesizable Verilog, verified with cocotb (RTL + post-PnR Gate-Level Simulation), and taken end-to-end through the **LibreLane RTL-to-GDSII** flow targeting the **SkyWater SKY130** 130 nm open-source PDK on a single Tiny Tapeout 1×1 tile (`161.0 µm × 111.52 µm`).

Through iterative Static Timing Analysis (STA), input pipelining, and zero-flag retiming, the design doubled its passing operating frequency from the **50 MHz (20 ns)** baseline to **100 MHz (10 ns)** with zero DRC, LVS, timing, or gate-level simulation errors.

---

## Architecture & Block Diagram

```text
                  +-----------------------------------------------------------------+
                  |                     tt_um_jananim2007_alu                       |
                  |                                                                 |
  ui_in[7:0] ---->| [ui_in_q] --+--> [reg_a] ---+                                   |
                  |             |               |   +-------------+                 |
  uio_in[1:0] --->| [mode_q] ---+--> (Control)  +-->| 8-Op Combin.|--> [result] --->|--> uo_out[7:0]
                  |             |               |   |  ALU Core   |       |         |
  uio_in[4:2] --->| [opcode_q] -|---------------+-->| (9-bit wide)|       +->(==0)->|--> uio_out[5] (Z)
                  |             +--> [reg_b] ---+   +-------------+                 |
                  |                                        |---------> [flag_c] --->|--> uio_out[6] (C)
  clk, rst_n ---->| (Synchronous Active-Low Reset)         +---------> [flag_n] --->|--> uio_out[7] (N)
                  +-----------------------------------------------------------------+
                    Stage 1: Input Regs               Stage 2: Execute & Output Regs
