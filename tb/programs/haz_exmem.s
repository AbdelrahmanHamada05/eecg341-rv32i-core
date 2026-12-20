# Both ALU inputs take the immediately preceding result. Expect x2 = 34.
addi x1, x0, 17
add x2, x1, x1
ebreak
