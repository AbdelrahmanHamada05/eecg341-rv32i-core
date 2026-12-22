jal x1,call
addi x3,x0,7
ebreak
call: addi x2,x1,1
jalr x4,x2,0
sw x1,0(x0)
ebreak
