# Verify byte and halfword stores, load extension and cache eviction.
addi x1,x0,-1
sw x1,0(x0)
addi x2,x0,128
sb x2,1(x0)
lb x3,1(x0)
lbu x4,1(x0)
sh x1,2(x0)
lh x5,2(x0)
lhu x6,2(x0)
sw x2,256(x0)
lw x7,0(x0)
ebreak