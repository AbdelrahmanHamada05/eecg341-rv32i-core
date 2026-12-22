# RV32I Pipelined Processor Group Project

**Team Size:** 4–6 students · **ISA:** RV32I · **Toolchain:** SystemVerilog + Verilator 5.0+ + Python 3  
**Final Deadline:** Tuesday, December 22, 2026 *(No late submissions accepted)*

This repository is the starter skeleton for building a 5-stage pipelined **RV32I** processor in SystemVerilog. It includes a working datapath skeleton (`rtl/`), module stubs for all phases, a standalone RV32I assembler (`sw/asm.py`), an expanded reference simulator (`sw/golden_model.py`), and a Verilator testbench harness (`tb/tb_core.sv`).

## Verified project results

### Phase 0

Run `make test PROGRAM=tb/programs/phase0_basic.s` on the original RTL. The 20-instruction baseline passed with Verilator 5.032. All 10 register-write and store records matched the reference model. The program stored 0x100b at address 0x20, loaded it into x8 and produced 0x100e in x9. EBREAK reached writeback after 23 testbench cycles.

[Load at PC 0x38 passing through all five stages](docs/results/phase0-load.png)

### Phase 1

The hazard unit forwards EX/MEM or MEM/WB results to either EX operand. EX/MEM has priority when both stages write the same register. Decode masks unused register fields so an immediate cannot trigger a stall. A true load-use dependency holds IF and ID and inserts one EX bubble. Writes to x0 cannot trigger forwarding or stalls.

Run the full Phase 0 and 1 regression from the repository root:

```sh
for test in tb/programs/phase0_basic.s tb/programs/sample_hazards.s tb/programs/haz_*.s; do
    make test PROGRAM="$test" || exit 1
done
```

All nine programs reached EBREAK and matched the golden trace on Verilator 5.032. The stall counts below were checked from the waveforms. The supplied sample failed before Phase 1, producing x5 = 0, and passed afterward with x5 = 30 and x6 = 25.

| Program | Checked behavior | Stall cycles |
|---|---|---:|
| phase0_basic | Original baseline still passes in 23 cycles | 0 |
| sample_hazards | Mixed dependencies and one load-use bubble | 1 |
| haz_exmem | Both ALU operands forwarded from EX/MEM, x2 = 34 | 0 |
| haz_memwb | Simultaneous MEM/WB and EX/MEM sources, x3 = 18 | 0 |
| haz_priority | Newest write selected for both operands, x2 = 22 | 0 |
| haz_x0 | Writes to x0 ignored, x2 = 0 and x3 = 7 | 0 |
| haz_load_use | Loaded value forwarded after one bubble, x5 = 46 | 1 |
| haz_store | Load-to-store dependency, x3 reads back 19 | 1 |
| haz_immediate | Immediate bits match the load destination, x3 = 5 | 0 |

[Forwarding selections and stall signals from the sample run](docs/results/phase1-hazards.png)

---

## 1. Project Phases & Outline

The phases below are provided purely as a structured outline to guide your implementation and verification before the final submission.

| Phase | Core Scope & Objectives | Key Starter Files |
| :--- | :--- | :--- |
| **Phase 0: Baseline Datapath Check** | Write your own simple **hazard-free** RV32I assembly program (spacing dependencies by 3+ instructions/`nop`s, covering ALU ops, `lui`, `sw`, `lw`, and `ebreak`) to verify the unmodified 5-stage pipeline passes against `sw/golden_model.py` and inspect its waveform in `dump.vcd`. | `tb/programs/phase0_basic.s`, `sw/asm.py` |
| **Phase 1: Pipeline Hazards** | Implement full forwarding (`EX/MEM` & `MEM/WB` → `EX`) with priority, `x0` protection, and 1-cycle load-use stalling. Write at least 5 directed `.s` hazard tests. | `rtl/hazard_unit.sv`, `rtl/core_top.sv` |
| **Phase 2: Exceptions & Branch Prediction** | Add RV32I branches (`BEQ/BNE/BLT/BGE/BLTU/BGEU`), precise exceptions (`ECALL`, illegal instruction, misaligned load/store) with pipeline flush & handler redirect, and upgrade static not-taken prediction to a **2-bit saturating-counter BHT + BTB**. Measure static vs. dynamic CPI and misprediction rate. | `rtl/branch_predictor.sv`, `rtl/id_stage.sv`, `rtl/ex_stage.sv`, `rtl/core_top.sv` |
| **Phase 3: Memory Hierarchy** | Insert a direct-mapped or 2-way set-associative **cache** and a 4–8 entry **TLB** (with single-level page table walk) in front of memory. Measure cache/TLB hit rates and CPI impact on locality traces. | `rtl/cache.sv`, `rtl/tlb.sv`, `rtl/if_stage.sv`, `rtl/mem_stage.sv` |
| **Bonus: Assertions & Coverage *(Optional)*** | Add Verilator-compatible assertions (`assert`) for at least 4 pipeline invariants (e.g., no double-retirement, no forwarding from squashed slots, bounded exception redirect) and functional coverage points (`cover` / `--coverage`) across hazards, branches, exceptions, and cache/TLB events. | `rtl/core_top.sv`, `tb/tb_core.sv` |

---

## 2. Repository Layout

```text
rv32i-core/
├── rtl/
│   ├── rv32i_pkg.sv          # Shared enums and ctrl_t struct
│   ├── regfile.sv            # 32x32 register file (with WB-to-ID bypass)
│   ├── alu.sv                # 32-bit RV32I ALU
│   ├── imem.sv, dmem.sv      # Ideal instruction and data memories
│   ├── if_stage.sv           # Fetch stage
│   ├── id_stage.sv           # Decode + ImmGen stage
│   ├── ex_stage.sv           # Execute + forwarding muxes
│   ├── mem_stage.sv          # Memory stage
│   ├── wb_stage.sv           # Writeback stage
│   ├── hazard_unit.sv        # [Phase 1 STUB]
│   ├── branch_predictor.sv   # [Phase 2 STUB]
│   ├── cache.sv              # [Phase 3 STUB]
│   ├── tlb.sv                # [Phase 3 STUB]
│   └── core_top.sv           # Top-level 5-stage pipeline
├── tb/
│   ├── tb_core.sv            # Verilator testbench (dumps dump.vcd & retire_log.txt)
│   └── programs/
│       ├── phase0_basic.s    # [Phase 0 STUB] Write your own hazard-free smoke test
│       ├── sample_hazards.s  # Phase 1 hazard test (FAILS until hazard_unit is done)
│       └── sample_branch.s   # Phase 2 loop/branch test (requires Phase 2 RTL)
├── sw/
│   ├── asm.py                # Standalone RV32I assembler (.s -> .hex)
│   ├── golden_model.py       # Reference RV32I simulator (Phases 0–3)
│   └── run_test.py           # Cross-platform assemble + simulate + diff runner
├── docs/
│   └── report_template.md    # Final report template (cover page, testbenches, AI usage)
└── Makefile                  # Verilator 5 build & test targets
```

---

## 3. Environment Setup

Use the same **Verilator 5.0+** environment verified during the Full Adder warm-up, plus **Python 3**:

* **Recommended (WSL Ubuntu 24.04 / Native Linux):**
  ```bash
  sudo apt update
  sudo apt install -y verilator build-essential make git python3 gtkwave
  ```
* **Windows without WSL (MSYS2 UCRT64 terminal):**
  ```bash
  pacman -S --needed --noconfirm mingw-w64-ucrt-x86_64-verilator mingw-w64-ucrt-x86_64-gcc make git mingw-w64-ucrt-x86_64-python
  ```
* **macOS:**
  ```bash
  brew install verilator make git python
  ```

---

## 4. Writing & Running Tests

### Step 1: Complete Phase 0 (Your Own Hazard-Free Smoke Test)
Open `tb/programs/phase0_basic.s` and write a simple RV32I program with **no data hazards, no branches, and no exceptions** (keep at least 3 independent instructions or `nop`s between any register write and a subsequent read, and end with `ebreak`). Then run:
```bash
make test PROGRAM=tb/programs/phase0_basic.s
```
Your program should compile cleanly and print **`PASS`** on the unmodified starter RTL, confirming you understand the datapath, assembler, and golden-model verification flow.

### Step 2: Run the Phase 1 Hazard Test
Next, run the default test target (`tb/programs/sample_hazards.s`):
```bash
make test
```
With the unmodified `hazard_unit.sv` stub, `sample_hazards.s` will **FAIL** the trace diff because `x3`, `x4`, `x5`, and `x6` suffer from unresolved RAW and load-use hazards. Once you implement `rtl/hazard_unit.sv`, `make test` should print **`PASS`**.

### Step 3: Run Any Custom Assembly Program
Write a `.s` file in `tb/programs/` ending with `ebreak`, then run:
```bash
make test PROGRAM=tb/programs/my_test.s
```
`sw/run_test.py` automatically assembles `.s` → `.hex`, runs your Verilator RTL simulation, runs `sw/golden_model.py`, and diffs `retire_log.txt` against `golden_log.txt`.

### Inspect Waveforms (Required for Your Demo)
Every run generates `dump.vcd` in the repository root:
```bash
gtkwave dump.vcd
```
*(Or click `dump.vcd` inside VS Code using the **WaveTrace** extension.)*

---

## 5. Final Submission Guidelines

* **Submission Platform:** Google Classroom
* **Submission Rule:** **One submission per group** (only one team member submits on behalf of the group; all group members' names and student IDs must be clearly listed on the **cover page** of the PDF report).
* **Deadline:** **Tuesday, December 22, 2026** — **No late submissions will be accepted.**

Each group must submit the following three items on Google Classroom:

1. **One ZIP Folder Containing All Project Files (`Group<N>_rv32i.zip`):**
   * Run `make clean` before zipping.
   * Include all modified `rtl/`, `tb/` (including `phase0_basic.s` and all custom testbenches and `.s`/`.hex` test cases), `sw/`, and `Makefile`.
2. **Final PDF Report (based on `docs/report_template.md`):**
   * **Cover Page:** Group number, all team members' full names, student IDs, and individual contributions (plus the demo video link for reference).
   * **Verification Documentation:** Detailed coverage of **all testbenches and test cases** built to verify Phases 0–3 (and Bonus if attempted), including CPI comparisons (Phase 2), cache/TLB hit-rate measurements (Phase 3), and waveform screenshots.
   * **Explicit AI Usage Section in Every Phase:** Document the AI tools and prompts used, what was generated, and how your team verified, corrected, or rejected the output against Verilator waveforms and the RV32I specification.
3. **Link to the Demo Video (~15 minutes):**
   * Record a clear ~15-minute demo video (e.g., uploaded to Google Drive / YouTube unlisted with view access enabled) running your testbenches in Verilator and walking through `dump.vcd` waveforms verifying baseline execution, hazards, branch prediction & precise exceptions, and cache/TLB behavior.
   * **Mandatory Participation:** **All group members must present and participate in the demo video**, clearly demonstrating their own individual contribution to the design and verification.

## Optional Bonus: Assertions and Coverage

The optional bonus adds pipeline invariant assertions and 31 named functional
coverage points for hazards, branches, exceptions, and cache/TLB behavior.
Run `make bonus` to build a separate coverage-enabled Verilator simulator,
execute the existing regression in five configurations, and validate the
coverage results. See [docs/bonus.md](docs/bonus.md) for the checks, coverage
scope, and generated CSV reports.
