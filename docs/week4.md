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
```

* **Stage 1 (Input Pipeline):** Latches `ui_in[7:0]`, `mode[1:0]`, and `opcode[2:0]` on `posedge clk` to decouple external I/O delay from the combinational ALU cone.
* **Stage 2 (Execute & Output):** Loads `reg_a`/`reg_b` or computes the 8-bit result (`result`), Carry (`flag_c`), and Negative (`flag_n`) flags. The Zero flag (`flag_z`) is derived post-register (`result == 8'd0`) to keep the 3-level OR comparator off the ALU critical path.

---

## Pinout & Control Encoding

| Port | Direction | Bits | Function |
| :--- | :---: | :---: | :--- |
| `ui_in` | Input | `[7:0]` | 8-bit operand data input (`A` or `B`) |
| `uo_out` | Output | `[7:0]` | 8-bit registered ALU result |
| `uio_in` | Input | `[1:0]` | Operation mode (`00`: Hold, `01`: Load A, `10`: Load B, `11`: Compute) |
| `uio_in` | Input | `[4:2]` | 3-bit ALU opcode (`000` ADD, `001` SUB, `010` AND, `011` OR, `100` XOR, `101` NOT, `110` SHL, `111` SHR) |
| `uio_out` | Output | `[7:5]` | Status flags: `[7]` Negative (`N`), `[6]` Carry/Borrow (`C`), `[5]` Zero (`Z`) |
| `uio_oe` | Output | `[7:0]` | Fixed `8'b1110_0000` (upper 3 bits output, lower 5 bits input) |
| `clk` / `rst_n` | Input | 1 each | System clock (`100 MHz`) and synchronous active-low reset |

---

## Timing Closure Progression (50 MHz → 100 MHz)

| Design Iteration | Clock Period | `nom_ss_100C_1v60` Setup Slack | Active Cells (FFs) | Tile Utilisation | Wire Length | Status |
| :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| **Baseline (Unpipelined)** | 20 ns (50 MHz) | +7.340 ns | 254 (26) | 16.137% | 5,795 µm | PASS |
| **Unpipelined Clock Sweep** | 10 ns (100 MHz) | −0.116 ns | 254 (26) | 16.137% | 5,810 µm | FAIL (`uio_in[4]` input path) |
| **Iter 1: Input Pipeline Regs** | 10 ns (100 MHz) | −0.237 ns | 289 (39) | 19.069% | 6,553 µm | FAIL (internal `flag_z` OR tree) |
| **Iter 2: + Post-Reg `flag_z`** | **10 ns (100 MHz)** | **+1.059 ns** | **287 (38)** | **18.734%** | **6,916 µm** | **PASS (0 setup violations)** |

---

## Physical Sign-Off & Gate-Level Simulation (GLS)

| Sign-Off Check | Tool / Job | Result | Key Metrics |
| :--- | :--- | :---: | :--- |
| **RTL Verification** | cocotb (`test`) | PASS | All 8 ALU ops + `Z`/`C`/`N` flags verified |
| **Gate-Level Simulation** | cocotb + SKY130 netlist (`gl_test`) | **PASS (28 s)** | Zero X-propagation or reset issues on post-PnR netlist |
| **Static Timing Analysis** | OpenSTA (`55-openroad-stapostpnr`) | **PASS** | `+1.059 ns` setup slack at 100 MHz (`nom_ss_100C_1v60`), 0 setup/hold violations |
| **DRC & LVS** | Magic / Netgen / KLayout (`precheck`) | **PASS (19/19)** | 0 DRC errors, 0 LVS errors, clean pin/layer/boundary checks |
| **Final Layout** | LibreLane (`sky130_fd_sc_hd`) | **Clean GDSII** | 287 active cells (38 FFs), 18.734% utilisation, 6,916 µm wire length |
