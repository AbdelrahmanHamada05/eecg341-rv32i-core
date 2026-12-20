# Independent work separates each register write from its first read.
lui  x1, 1             # 0x1000
addi x2, x0, 9
addi x3, x0, 4
addi x4, x0, 32        # data address
addi x5, x1, 7         # 0x1007
nop
sub  x6, x2, x3        # 5
nop
nop
add  x7, x5, x3        # 0x100b
nop
nop
nop
sw   x7, 0(x4)
lw   x8, 0(x4)
nop
nop
nop
xor  x9, x8, x6        # 0x100e
ebreak
