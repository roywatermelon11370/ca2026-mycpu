// SPDX-License-Identifier: MIT
    .text
    .globl main
    .type main, @function
main:
    li   t1, 0x00123456
    la   t2, ram_cell
    li   t0, 10

ram_loop:
    nop
    sw   t1, 0(t2)
    sw   t1, 0(t2)
    sw   t1, 0(t2)
    sw   t1, 0(t2)
    addi t0, t0, -1
    nop
    bnez t0, ram_loop

    li   t2, 0x20000044       // VGA_PALETTE entry 1
    li   t0, 10

vga_loop:
    nop
    sw   t1, 0(t2)
    sw   t1, 0(t2)
    sw   t1, 0(t2)
    sw   t1, 0(t2)
    addi t0, t0, -1
    nop
    bnez t0, vga_loop

    // Read both locations back, outside the measured loops.
    lw   t3, 0(t2)
    bne  t3, t1, failed
    la   t2, ram_cell
    lw   t3, 0(t2)
    bne  t3, t1, failed
    li   a0, 0
    ret

failed:
    li   a0, 1
    ret

    .size main, .-main

    .bss
    .balign 4
ram_cell:
    .zero 4
