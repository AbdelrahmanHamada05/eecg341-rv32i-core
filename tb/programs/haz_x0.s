# Writes and loads to x0 must never forward or stall a consumer.
addi x1, x0, 27
sw x1, 0(x0)
addi x0, x1, 5
add x2, x0, x0
lw x0, 0(x0)
addi x3, x0, 7
ebreak
