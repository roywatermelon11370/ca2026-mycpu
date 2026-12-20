// SPDX-License-Identifier: MIT
// quiz-sine: write the routines of Problem D of the quiz here, in RV32I
// assembly. The contracts are in quiz-sine.h; the checks in main.c say what each
// routine must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// The harness gives no table: the coefficients A, B and C of quiz_sinq are yours
// to derive and to place (quiz-sine.h says how), and so is Q = 1024.
// Implement the fixed-point operations without floating-point or M instructions.

    .text

    .globl quiz_f32_to_bf16
    .type quiz_f32_to_bf16, @function
quiz_f32_to_bf16:               # a0 = the BF16 pattern of the binary32 pattern a0 (no NaN)
    srli    t0, a0, 16
    lui     t1, 8               # 0x8000
    andi    t0, t0, 1           # parity of the retained part
    addi    t1, t1, -1          # 0x7fff
    add     t1, t1, t0
    add     a0, a0, t1
    srli    a0, a0, 16
    ret
    .size quiz_f32_to_bf16, .-quiz_f32_to_bf16

    .globl quiz_fold
    .type quiz_fold, @function
quiz_fold:                      # a0 = r (0 to Q), a1 = 1 when the sine of the angle a0 is negative
    srli    a1, a0, 11
    andi    a0, a0, 0x7ff       # position within a half turn
    andi    a1, a1, 1           # sign of the half turn
    addi    t0, a0, -1024       # p - Q
    srai    t1, t0, 31
    xor     t0, t0, t1
    sub     t0, t0, t1          # abs(p - Q)
    li      a0, 1024
    sub     a0, a0, t0          # r = Q - abs(p - Q)
    ret
    .size quiz_fold, .-quiz_fold

    .globl quiz_mulq15
    .type quiz_mulq15, @function
quiz_mulq15:                    # a0 = (a0 * a1) >> 15, unsigned, the product below 2^32
    bgeu    a0, a1, .Lmq_ready
    mv      t0, a0
    mv      a0, a1
    mv      a1, t0              # use the smaller operand as multiplier
.Lmq_ready:
    mv      t0, a0
    li      a0, 0               # product accumulator
    beqz    a1, .Lmq_done
.Lmq_loop:
    andi    t1, a1, 1
    andi    t2, a1, 2
    beqz    t1, .Lmq_bit1
    add     a0, a0, t0
.Lmq_bit1:
    beqz    t2, .Lmq_next
    slli    t3, t0, 1
    add     a0, a0, t3
.Lmq_next:
    srli    a1, a1, 2
    slli    t0, t0, 2
    bnez    a1, .Lmq_loop
.Lmq_done:
    srli    a0, a0, 15          # floor, with no rounding bias
    ret
    .size quiz_mulq15, .-quiz_mulq15

    .globl quiz_sinq
    .type quiz_sinq, @function
quiz_sinq:                      # a0 = P(x / Q) in Q15, x = a0 from 0 to Q
    addi    sp, sp, -16
    sw      ra, 12(sp)
    sw      s0, 8(sp)
    sw      s1, 4(sp)
    mv      s0, a0              # keep x across calls

    # u^2 in Q15: (32*x)^2 >> 15 = (x * (1024*x)) >> 15.
    slli    a1, a0, 10
    jal     ra, quiz_mulq15
    mv      s1, a0              # u2

    # C = 2269 = 2048 + 256 - 32 - 4 + 1.
    slli    t0, s1, 11
    slli    t1, s1, 8
    slli    t2, s1, 5
    slli    t3, s1, 2
    add     t0, t0, t1
    sub     t0, t0, t2
    sub     t0, t0, t3
    add     t0, t0, s1
    srli    t0, t0, 15
    li      t1, 20922           # B
    sub     a1, t1, t0          # t = B - floor(C*u2/2^15)

    mv      a0, s1
    jal     ra, quiz_mulq15
    li      t0, 51421           # A
    sub     a1, t0, a0          # t = A - floor(u2*t/2^15)

    # u*t >> 15 = x*(t << 5) >> 15, keeping the multiplier small.
    slli    a1, a1, 5
    mv      a0, s0
    jal     ra, quiz_mulq15

    lw      s1, 4(sp)
    lw      s0, 8(sp)
    lw      ra, 12(sp)
    addi    sp, sp, 16
    ret
    .size quiz_sinq, .-quiz_sinq
