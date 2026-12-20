# Forward store data, then stall once for load-to-store data.
addi x1, x0, 19
sw x1, 0(x0)
lw x2, 0(x0)
sw x2, 4(x0)
lw x3, 4(x0)
ebreak
