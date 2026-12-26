// SPDX-License-Identifier: MIT
    .text
    .globl main
    .type main, @function
    .option push
    .option arch, +zicsr
main:
    li   t3, 1                 # Event 1: divider busy
    csrw mhpmevent3, t3
    csrw mhpmcounter3, zero
    csrw mhpmcounter3h, zero
    li   t0, 10
    nop
    nop
    nop
    nop

loop:
    addi t0, t0, -1
    nop
    csrr t1, mhpmcounter3
    addi t2, t1, 0
    bnez t0, loop

    mv   a0, t2
    ret
    .option pop
