# Two in-flight writes target x1. Both operands must use the newer 11.
addi x1, x0, 3
addi x1, x1, 8
add x2, x1, x1
ebreak
