# One bubble, then forward the loaded 23 to both ALU inputs.
addi x1, x0, 23
sw x1, 0(x0)
lw x4, 0(x0)
add x5, x4, x4
ebreak
