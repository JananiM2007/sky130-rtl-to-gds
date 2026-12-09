# Week 2 — Synthesis, Place & Route (`tt_um_jananim2007_alu`)

## LibreLane RTL-to-GDS Flow

### 1. Synthesis
Synthesis translates my behavioural Verilog (`src/project.v`) into a gate-level netlist mapped to SKY130 standard cells using Yosys. The tool analyses the logic equations for the 8 ALU operations and status flags, optimises away redundancy, and maps them to physical gates (such as `dfxtp` flip-flops and complex AOI/OAI cells). Interestingly, although my RTL declares 27 register bits (`reg_a`, `reg_b`, `result`, and 3 flags), Yosys synthesised only 26 flip-flops—automatically merging `flag_n` with `result[7]` since both latch `alu_wide[7]` under the exact same condition.

### 2. Floorplan
Floorplanning defines the physical boundary of the chip—a single 1×1 Tiny Tapeout tile (~167 µm × 108 µm)—along with standard-cell rows, I/O pin locations along the top edge, and the Power Distribution Network (PDN). It also inserts well-tap cells (`tapvpwrvgnd`) at regular intervals to prevent latch-up and sets up the `met4` vertical power (`VPWR`) and ground (`VGND`) straps that feed every row.

### 3. Placement
During placement, LibreLane positions all 254 active standard cells onto the floorplan rows to minimise wire length and timing delay. Because Tiny Tapeout's I/O pins sit along the top edge of the tile, the placer clustered my ALU logic tightly near the top-center to keep critical paths short, leaving the rest of the tile open for decoupling capacitors and filler cells.

### 4. Clock-Tree Synthesis (CTS)
CTS builds a balanced clock distribution network from the `clk` input pin to all 26 flip-flops so the clock edge arrives at every register at nearly the same time (minimising clock skew). In my build, the tool inserted clock buffers (`clkbuf`) and 18 clock delay buffers (`clkdlybuf4s25`) to balance skew and fix any hold-time paths across the ALU registers.

### 5. Routing
Routing physically connects the placed standard cells and I/O pins using SKY130's metal layers (`met1`–`met3` for local and inter-cell signals, with vias linking layers) without causing shorts or congestion. After routing, the tool fills all remaining empty space in the rows with 3,788 `decap` and `fill` cells to stabilise the power rails and meet foundry metal-density rules. My ALU routed cleanly with a total wire length of 5,795 µm.

### 6. DRC (Design Rule Check)
DRC verifies the final GDSII geometry against the SKY130 foundry's manufacturing rules—checking minimum metal widths, spacing, via enclosures, and density constraints. Passing DRC (along with Tiny Tapeout's `precheck`) confirms the layout can actually be fabricated on silicon without physical defects.

### 7. LVS (Layout vs. Schematic)
LVS extracts a transistor-level netlist back out of the final routed GDSII layout and compares it against the synthesised gate-level netlist. Passing LVS guarantees that the physical polygons on silicon match the intended circuit connectivity one-to-one, with no missing nets, accidental shorts, or swapped pins.

---

## Implementation Metrics

| Metric | Value |
| :--- | :--- |
| **Tile Size** | 1×1 (`167 µm × 108 µm`) |
| **Active Standard Cells** | 254 (excluding fill & tap cells) |
| **Tile Utilisation** | 16.137% |
| **Total Routed Wire Length** | 5,795 µm |
| **Linter / Precheck / GL Test** | Passed (`gl_test` verified on SKY130 gate-level netlist) |

### Cell Usage Breakdown

| Category | Standard Cells Used | Count |
| :--- | :--- | :---: |
| **Combo Logic** | `and2b`, `o211a`, `o2111a`, `a22o`, `a2111o`, `nor3b`, `or3b`, `a21oi`, `o21a`, `o22a`, `a311o`, `a221o`, `a21o`, `a21bo`, `a32o`, `a211o`, `o21ba`, `a31o`, `a2bb2o`, `o31a`, `o22ai`, `o311a`, `o32a`, `o21ai`, `and4b`, `and4bb`, `or4bb` | 96 |
| **OR / XOR** | `or2`, `or3`, `xor2`, `or4` | 37 |
| **Flip-Flops** | `dfxtp` | 26 |
| **NOR / XNOR** | `nor2`, `xnor2`, `nor3` | 20 |
| **Clock** | `clkdlybuf4s25` | 18 |
| **Misc** | `dlygate4sd3`, `conb` | 16 |
| **AND** | `and3`, `and2` | 13 |
| **NAND** | `nand2b`, `nand2` | 11 |
| **Buffer** | `buf`, `clkbuf` | 11 |
| **Inverter** | `inv` | 5 |
| **Multiplexer** | `mux2` | 1 |
| **Active Cells Subtotal** | — | **254** |
| **Tap Cells** | `tapvpwrvgnd` | 225 |
| **Fill / Decap Cells** | `decap`, `fill` | 3,788 |

---

## 3D GDS Layout (SKY130)

![Registered 8-bit ALU 3D GDS Layout](./layout_3d.jpg)

*Full 1×1 SKY130 tile view from the Tiny Tapeout 3D GDS viewer: the 254 active ALU cells and signal routing (`met1`–`met3`) cluster near the top I/O pins, crossed by vertical `met4` power straps, with `decap`/`fill` cells occupying the remaining rows.*
