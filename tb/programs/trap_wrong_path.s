beq x0,x0,ok
ecall
.word 0xffffffff
ok: addi x1,x0,11
ebreak
