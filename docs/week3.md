# Week 3 — Static Timing Analysis & Timing Closure (`tt_um_jananim2007_alu`)

## Clock Sweep & Timing Closure Summary

Starting from the default **20 ns (50 MHz)** baseline, I lowered `CLOCK_PERIOD` in `src/config.json` to **10 ns (100 MHz)** to force a setup violation, extracted the failing critical paths from post-PnR OpenSTA reports (`55-openroad-stapostpnr/nom_ss_100C_1v60/checks.rpt`), and closed timing at **100 MHz** through two targeted RTL optimisations.

| Design Iteration | Clock Period | Target Freq | Setup Slack (`nom_ss_100C_1v60`) | Worst Setup Slack (`max_ss_100C_1v60`) | Active Cells (FFs) | Utilisation | Wire Length | Status |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| **Baseline** | 20 ns | 50 MHz | +7.340 ns | +7.290 ns | 254 (26) | 16.137% | 5,795 µm | PASS |
| **Clock Sweep (Unpipelined)** | 10 ns | 100 MHz | −0.116 ns | −0.164 ns | 254 (26) | 16.137% | 5,810 µm | FAIL |
| **Iter 1: Input Pipeline Regs** | 10 ns | 100 MHz | −0.237 ns | −0.297 ns | 289 (39) | 19.069% | 6,553 µm | FAIL |
| **Iter 2: + Post-Reg `flag_z`** | **10 ns** | **100 MHz** | **+1.059 ns** | **MET** | **287 (38)** | **18.734%** | **6,916 µm** | **PASS (0 setup viols)** |

---

## Critical Path Investigation & Fixes

### Bottleneck 1 — Unregistered Input Path (Unpipelined at 10 ns)
* **Startpoint:** `uio_in[4]` (input port — opcode MSB, carrying a `2.000 ns` external input delay)
* **Endpoint:** `_390_` (`sky130_fd_sc_hd__dfxtp_2`)
* **Path:** `uio_in[4]` → `clkdlybuf4s25_1` (`0.750 ns`) → **11 combinational gates** (`or3b_4`, `and3_2`, `or3_2`, `a21o_2`, `a31o_2`, `and2b_2`, `o311a_2`, `o21ai_2`, `or4bb_2` at `1.374 ns`, `a31o_2`, `o211a_2`) → `_390_/D`
* **Timing:** Arrival `10.144 ns` vs. Required `10.027 ns` → **−0.116 ns slack** (`−0.164 ns` in `max_ss_100C_1v60`).
* **Fix 1:** Added a 1-cycle input pipeline register stage (`ui_in_q`, `mode_q`, `opcode_q`) in `src/project.v` and added 1 wait cycle in `test/test.py`. This decoupled the 2.0 ns external input delay from the ALU logic cone and improved typical-corner slack (`nom_tt_025C_1v80`) from **+4.002 ns** to **+5.240 ns**.

### Bottleneck 2 — Zero-Flag OR Tree Behind ALU (Iter 1 at 10 ns)
* **Startpoint:** `_394_` (`opcode_q[0]` flip-flop)
* **Endpoint:** `_420_` (`flag_z` flip-flop)
* **Why it failed:** Registering the inputs exposed a single internal reg-to-reg bottleneck where the 8-bit zero comparator (`flag_z <= (alu_wide[7:0] == 8'd0)`) stacked three extra OR gates (`or3_2` `1.023 ns` → `or3_2` `1.054 ns` → `or4_2` `1.444 ns`, totalling **3.521 ns**) behind the 8-bit adder and opcode mux, pushing arrival to `10.494 ns` against `10.257 ns` required (**−0.237 ns** slack).
* **Fix 2:** Removed the `flag_z` flip-flop and derived `wire flag_z = (result == 8'd0);` directly from the registered `result` output. This saved 1 flip-flop, added zero extra clock latency, and cut the critical path arrival time from **10.494 ns** down to **9.079 ns** (`opcode_q[0]` → `_416_/D`).

---

## Final Sign-Off Result (10 ns / 100 MHz)
* **Setup Slack (`nom_ss_100C_1v60`):** **+1.059 ns (MET)**, `0` setup violations
* **Active Standard Cells:** **287** (38 flip-flops; +33 cells over the 254 unpipelined baseline)
* **Tile Utilisation / Wire Length:** **18.734%** / **6,916 µm**
* **Verification:** All 19 Tiny Tapeout `precheck` checks, cocotb RTL `test`, and gate-level `gl_test` passed cleanly at 100 MHz.
