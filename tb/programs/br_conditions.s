# Each condition resolves in both directions. Wrong paths write x31.
addi x1,x0,-1
addi x2,x0,1
blt x1,x2,a
addi x31,x0,1
a: bge x1,x2,bad
bltu x2,x1,b
addi x31,x0,2
b: bgeu x2,x1,bad
bne x1,x2,c
addi x31,x0,3
c: beq x1,x2,bad
bge x2,x2,d
addi x31,x0,4
d: blt x2,x2,bad
bgeu x1,x2,e
addi x31,x0,5
e: bltu x1,x2,bad
beq x1,x1,f
addi x31,x0,6
f: bne x1,x1,bad
addi x3,x0,42
ebreak
bad: addi x31,x0,7
ebreak
