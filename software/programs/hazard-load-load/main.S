// SPDX-License-Identifier: MIT
    .text
    .globl main
    .type main, @function
main:
    addi sp, sp, -16
    sw   s0, 0(sp)
    la   t2, cell
    li   t0, 10
    nop
    nop
    nop
    nop

loop:
    lw   a1, 8(t2)
    lw   s0, 0(a1)
    addi t0, t0, -1
    nop
    nop
    bnez t0, loop

    li   t1, 42
    xor  a0, s0, t1
    snez a0, a0
    lw   s0, 0(sp)
    addi sp, sp, 16
    ret

    .data
    .align 2
cell:
    .word 0, 0, target
    .align 2
target:
    .word 42
