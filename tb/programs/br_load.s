addi x1,x0,17
sw x1,0(x0)
lw x2,0(x0)
beq x1,x2,ok
sw x0,0(x0)
ebreak
ok: lw x3,0(x0)
ebreak
