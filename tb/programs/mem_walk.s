# Five distinct pages exceed four FIFO entries. Verify values on revisit.
addi x1,x0,17
sw x1,0(x0)

addi x2,x0,1024
sw x2,4(x2)

add x2,x2,x2
sw x2,8(x2)

addi x2,x2,1024
sw x2,12(x2)

addi x2,x2,1024
sw x2,16(x2)

lw x3,0(x0)
lw x4,16(x2)

ebreak