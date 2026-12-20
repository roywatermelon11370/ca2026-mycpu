// SPDX-License-Identifier: MIT
// quiz-arith: write the routines of Problem C of the quiz here, in RV32I
// assembly. The contracts are in quiz-arith.h; the checks in main.c say what each
// routine must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// Arithmetic uses only base integer operations, including shifts and compares.

    .text

    .globl quiz_mulu
    .type quiz_mulu, @function
quiz_mulu:                      # a0 = a * b modulo 2^32, a = a0, b = a1
    bgeu    a0, a1, .Lmul_ready
    mv      t0, a0
    mv      a0, a1
    mv      a1, t0
.Lmul_ready:
    mv      t0, a0              # multiplicand
    li      a0, 0              # accumulator
    beqz    a1, .Lmul_done
.Lmul_loop:
    andi    t1, a1, 1
    andi    t2, a1, 2
    beqz    t1, .Lmul_bit1
    add     a0, a0, t0
.Lmul_bit1:
    beqz    t2, .Lmul_next
    slli    t3, t0, 1
    add     a0, a0, t3
.Lmul_next:
    srli    a1, a1, 2          # consume two multiplier bits
    slli    t0, t0, 2
    bnez    a1, .Lmul_loop
.Lmul_done:
    ret
    .size quiz_mulu, .-quiz_mulu

    .globl quiz_qmul15
    .type quiz_qmul15, @function
quiz_qmul15:                    # a0 = a * b in Q15, rounded, a tie away from zero
    srai    t0, a0, 31
    srai    t1, a1, 31
    xor     t2, t0, t1         # sign mask for the result
    xor     a0, a0, t0
    xor     a1, a1, t1
    sub     a0, a0, t0          # absolute operands
    sub     a1, a1, t1
    addi    sp, sp, -16
    sw      ra, 12(sp)
    sw      t2, 8(sp)
    jal     ra, quiz_mulu
    lw      t2, 8(sp)
    lw      ra, 12(sp)
    addi    sp, sp, 16
    lui     t0, 4              # rounding bias 0x4000
    add     a0, a0, t0
    srli    a0, a0, 15
    xor     a0, a0, t2
    sub     a0, a0, t2          # restore sign after rounding
    ret
    .size quiz_qmul15, .-quiz_qmul15

    .globl quiz_udivmod
    .type quiz_udivmod, @function
quiz_udivmod:                   # a0 = n / d, a1 = n % d (unsigned, d != 0)
    bltu    a0, a1, .Ldiv_small
    li      t0, 1              # quotient bit paired with aligned divisor
    li      t1, 0              # accumulated quotient
    srli    t2, a0, 16
    bltu    t2, a1, .Ldiv_align8
    slli    a1, a1, 16
    slli    t0, t0, 16
.Ldiv_align8:
    srli    t2, a0, 8
    bltu    t2, a1, .Ldiv_align4
    slli    a1, a1, 8
    slli    t0, t0, 8
.Ldiv_align4:
    srli    t2, a0, 4
    bltu    t2, a1, .Ldiv_align2
    slli    a1, a1, 4
    slli    t0, t0, 4
.Ldiv_align2:
    srli    t2, a0, 2
    bltu    t2, a1, .Ldiv_align1
    slli    a1, a1, 2
    slli    t0, t0, 2
.Ldiv_align1:
    srli    t2, a0, 1
    bltu    t2, a1, .Ldiv_loop
    slli    a1, a1, 1
    slli    t0, t0, 1
.Ldiv_loop:
    bltu    a0, a1, .Ldiv_next
    sub     a0, a0, a1
    or      t1, t1, t0
.Ldiv_next:
    srli    a1, a1, 1
    srli    t0, t0, 1
    bnez    t0, .Ldiv_loop
    mv      a1, a0
    mv      a0, t1
    ret
.Ldiv_small:
    mv      a1, a0
    li      a0, 0
    ret
    .size quiz_udivmod, .-quiz_udivmod

    .globl quiz_isqrt
    .type quiz_isqrt, @function
quiz_isqrt:                     # a0 = floor(sqrt(x)), a1 = x - a0 * a0
    li      t0, 1              # highest power of four not exceeding x
    li      t1, 0              # partial root
    mv      t3, a0
    beqz    a0, .Lsqrt_done
    srli    t2, t3, 16
    beqz    t2, .Lsqrt_align8
    mv      t3, t2
    slli    t0, t0, 16
.Lsqrt_align8:
    srli    t2, t3, 8
    beqz    t2, .Lsqrt_align4
    mv      t3, t2
    slli    t0, t0, 8
.Lsqrt_align4:
    srli    t2, t3, 4
    beqz    t2, .Lsqrt_align2
    mv      t3, t2
    slli    t0, t0, 4
.Lsqrt_align2:
    srli    t2, t3, 2
    beqz    t2, .Lsqrt_loop
    slli    t0, t0, 2
.Lsqrt_loop:
    add     t2, t1, t0         # trial subtraction
    srli    t1, t1, 1
    bltu    a0, t2, .Lsqrt_next
    sub     a0, a0, t2
    add     t1, t1, t0
.Lsqrt_next:
    srli    t0, t0, 2
    bnez    t0, .Lsqrt_loop
.Lsqrt_done:
    mv      a1, a0
    mv      a0, t1
    ret
    .size quiz_isqrt, .-quiz_isqrt

    .globl quiz_smin
    .type quiz_smin, @function
quiz_smin:                      # a0 = the smaller of a0 and a1 (signed)
    slt     t0, a0, a1
    xor     t1, a0, a1
    sub     t0, zero, t0        # all ones if a < b, otherwise zero
    and     t1, t1, t0
    xor     a0, a1, t1
    ret
    .size quiz_smin, .-quiz_smin

    .globl quiz_clz5
    .type quiz_clz5, @function
quiz_clz5:                      # a0 = the leading zeros of a0 (a0 != 0)
    li      t0, 31
    srli    t1, a0, 16
    beqz    t1, .Lclz8
    mv      a0, t1
    addi    t0, t0, -16
.Lclz8:
    srli    t1, a0, 8
    beqz    t1, .Lclz4
    mv      a0, t1
    addi    t0, t0, -8
.Lclz4:
    srli    t1, a0, 4
    beqz    t1, .Lclz2
    mv      a0, t1
    addi    t0, t0, -4
.Lclz2:
    srli    t1, a0, 2
    beqz    t1, .Lclz1
    mv      a0, t1
    addi    t0, t0, -2
.Lclz1:
    srli    a0, a0, 1          # final value is either one or a two-bit value
    sub     a0, t0, a0
    ret
    .size quiz_clz5, .-quiz_clz5
