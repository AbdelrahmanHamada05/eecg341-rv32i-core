# A miss overlaps WB forwarding, a branch, then a precise trap.
addi x1,x0,41
sw x1,0(x0)
addi x2,x1,1
lw x3,256(x0)
beq x2,x0,bad
lw x4,0(x0)
bne x4,x1,bad
sw x2,512(x0)
ecall
bad: sw x0,0(x0)
ebreak
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
nop
handler: lw x5,512(x0)
lw x6,0(x0)
ebreak
