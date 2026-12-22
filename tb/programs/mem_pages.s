# Sixteen store/load pairs. Stride in bytes: 1024.
addi x1,x0,16
addi x2,x0,0
loop: sw x1,0(x2)
lw x3,0(x2)
add x4,x4,x3
addi x2,x2,1024
addi x1,x1,-1
bne x1,x0,loop
ebreak
