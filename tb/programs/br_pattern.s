# Alternating inner decision and a predictable back edge.
addi x1,x0,32
loop: andi x2,x1,1
beq x2,x0,skip
addi x3,x3,1
skip: addi x1,x1,-1
bne x1,x0,loop
ebreak
