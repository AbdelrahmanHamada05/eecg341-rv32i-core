# ============================================================
# sample_branch.s — Phase 2 sample program (loop with branch)
# Computes sum(1..5) = 15 in x3.
# Note: Requires Phase 2 branch support in RTL to pass!
# ============================================================
    addi x1, x0, 1        # i = 1
    addi x2, x0, 6        # limit = 6
    addi x3, x0, 0        # sum = 0
loop:
    add  x3, x3, x1       # sum += i
    addi x1, x1, 1        # i++
    bne  x1, x2, loop     # if (i != 6) goto loop
    sw   x3, 4(x0)        # mem[4] = 15
    ebreak
