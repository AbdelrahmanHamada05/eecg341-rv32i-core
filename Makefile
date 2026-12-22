# ============================================================
# Makefile — RV32I Pipelined Core (Verilator 5+)
# ============================================================
VERILATOR  = verilator
PYTHON     ?= python3
TOP_MODULE ?= tb_core
BUILD_DIR  = obj_dir
SIM_BIN    = $(BUILD_DIR)/V$(TOP_MODULE)

PROGRAM    ?= tb/programs/sample_hazards.s
MAX_CYCLES ?= 1000

# List rv32i_pkg.sv first so all modules see shared types
RTL_SRCS = rtl/rv32i_pkg.sv \
           rtl/regfile.sv \
           rtl/alu.sv \
           rtl/imem.sv \
           rtl/dmem.sv \
           rtl/if_stage.sv \
           rtl/id_stage.sv \
           rtl/ex_stage.sv \
           rtl/mem_stage.sv \
           rtl/wb_stage.sv \
           rtl/hazard_unit.sv \
           rtl/branch_predictor.sv \
           rtl/cache.sv \
           rtl/tlb.sv \
           rtl/core_top.sv

TB_SRCS  = tb/tb_core.sv

# Verilator 5 flags
VFLAGS = --binary --timing --trace --assert -Wall \
         --timescale 1ns/1ps \
         -Wno-DECLFILENAME -Wno-UNUSEDSIGNAL -Wno-UNUSEDPARAM \
         --top-module $(TOP_MODULE)

.PHONY: all build test assemble bonus clean

all: test

build: $(SIM_BIN)

$(SIM_BIN): $(RTL_SRCS) $(TB_SRCS) tb/bonus.svh
	$(VERILATOR) $(VFLAGS) --Mdir $(BUILD_DIR) $(RTL_SRCS) $(TB_SRCS)

test: build
	$(PYTHON) sw/run_test.py $(PROGRAM) --sim $(SIM_BIN) --max-cycles $(MAX_CYCLES)

assemble:
	$(PYTHON) sw/asm.py $(PROGRAM)

# Keep assertion/coverage instrumentation in a separate simulator build.
BONUS_BUILD_DIR = obj_bonus
BONUS_BIN = $(BONUS_BUILD_DIR)/V$(TOP_MODULE)

$(BONUS_BIN): $(RTL_SRCS) $(TB_SRCS) tb/bonus.svh
	$(VERILATOR) $(VFLAGS) --coverage --Mdir $(BONUS_BUILD_DIR) $(RTL_SRCS) $(TB_SRCS)

bonus: $(BONUS_BIN)
	$(PYTHON) sw/regress.py --sim $(BONUS_BIN) --out bonus_runs
	$(PYTHON) sw/bonus.py --results bonus_runs

clean:
	rm -rf $(BUILD_DIR) $(BONUS_BUILD_DIR) bonus_runs *.vcd coverage.dat retire_log.txt golden_log.txt
