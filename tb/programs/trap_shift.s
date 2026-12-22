# Older store must finish. Fault and younger operations must be squashed.
addi x1,x0,37
addi x3,x0,9
sw x1,0(x0)
.word 0x02009193
sw x0,0(x0)
addi x3,x0,99
ebreak
# Pad to the handler at 0x100.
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
nop
nop
nop
nop
handler: lw x8,0(x0)
add x9,x8,x3
ebreak
