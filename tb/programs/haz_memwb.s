# One independent instruction separates producer and consumer. Expect x3 = 18.
addi x1, x0, 21
addi x2, x0, 3
sub x3, x1, x2
ebreak
