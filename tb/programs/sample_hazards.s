# ============================================================
# sample_hazards.s — Phase 1 sample program
# Exercises:
#   - EX/MEM forwarding (back-to-back RAW hazard)
#   - MEM/WB forwarding (2-cycle RAW hazard)
#   - Load-use stall + forwarding
#   - WB-to-ID register file bypass (3-cycle RAW hazard)
# ============================================================
    addi x1, x0, 5        # x1 = 5
    addi x2, x0, 10       # x2 = 10
    add  x3, x1, x2       # RAW (EX/MEM on x2, MEM/WB on x1) -> x3 = 15
    sw   x3, 0(x0)        # mem[0] = 15 (EX/MEM forward on x3)
    lw   x4, 0(x0)        # x4 = 15
    add  x5, x4, x4       # Load-use stall + forward -> x5 = 30
    sub  x6, x5, x1       # EX/MEM forward on x5 -> x6 = 25
    ebreak                # Clean simulation halt
