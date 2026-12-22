# Optional Bonus: Assertions and Functional Coverage

This bonus adds a passive checker to the existing testbench and a separate
Verilator build with functional coverage instrumentation. It does not change
the processor datapath.

## Pipeline invariants

The monitor in tb/bonus.svh samples the DUT on clock edges and never drives
pipeline controls. It checks:

- **Retirement:** each accepted MEM transfer appears valid in WB on the next
  sample, with the matching PC. This detects lost or repeated retirement.
- **Redirect and squash:** a redirect selects its target and invalidates the
  younger IF/ID and ID/EX slots.
- **Precise exceptions:** a fault redirects to address 0x100 and the faulting
  instruction does not enter EX/MEM.
- **Memory back-pressure:** the front end and outstanding EX/MEM request stay
  stable while a cache or TLB wait is active.
- **Load-use interlock:** IF and ID remain held and EX receives a bubble.
- **Forwarding:** each selected bypass has a live producer, ignores x0, does
  not forward an EX/MEM load before it is ready, and gives the newest producer
  priority.
- **Store acceptance:** backing memory is written only for an accepted store.
- **Control priority:** a memory wait blocks redirects and trap redirects take
  priority over branch recovery.

Assertions use delayed history for events whose registered consequences are
visible on the following clock edge.

## Functional coverage

The 31 named cover points span EX/MEM and MEM/WB forwarding, newest-producer
priority, load-use/load-to-store/load-to-branch hazards, ECALL and illegal
instructions, misaligned loads and stores, wrong-path exception squashing,
correct and incorrect branch predictions, cache/TLB first-probe hits and
misses, and taken/fall-through outcomes for BEQ, BNE, BLT, BGE, BLTU, and BGEU.

Coverage is collected in a separate instrumented simulator so ordinary
builds do not mix coverage data with the default test run. The bonus target
runs the existing assembly regression in five configurations:
static, dynamic, dynamic-cache, dynamic-tlb, and dynamic-cache-tlb.

## Run

From the repository root, run:

    make bonus

This builds obj_bonus, runs the regression into bonus_runs, and checks each
coverage file against that run's branch, trap, cache, and TLB metrics.
The checker fails when a named point is missing, any selected scenario is
uncovered, or event totals disagree with regression counters. It writes
bonus_runs/by_run.csv and bonus_runs/functional.csv.

Run make clean to remove generated build and coverage artifacts.

## Tool requirements

GNU Make, Verilator 5 with assertion and coverage support, a C++ compiler,
and Python 3 are required. The assertions are Verilator-compatible immediate
assertions, and the functional points use cover property with --coverage.
