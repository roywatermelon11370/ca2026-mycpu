// SPDX-License-Identifier: MIT
// quiz-nn: write the routines of Problem E of the quiz here, in RV32I assembly.
// The contracts are in quiz-nn.h; the checks in main.c say what each routine
// must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// quiz_states (the array of states) is defined by main.c: use
// lui/addi with %hi(quiz_states) and %lo(quiz_states). The tables of the network
// come in through the pointer in a1 of quiz_net.
// Implement the state operations, fixed-point network, and recursive search.

    .text

    .globl quiz_rank
    .type quiz_rank, @function
quiz_rank:                      # a0 = p * 1197 + o, p = a0, o = a1
    slli    t0, a0, 3           # 8*p
    add     t0, t0, a0          # 9*p
    slli    t0, t0, 1           # 18*p
    add     t0, t0, a0          # 19*p
    slli    a0, t0, 6           # 64*19*p
    sub     a0, a0, t0          # 63*19*p = 1197*p
    add     a0, a0, a1
    ret
    .size quiz_rank, .-quiz_rank

    .globl quiz_slot
    .type quiz_slot, @function
quiz_slot:                      # a0 = quiz_states + 130 * i, i = a0
    slli    t0, a0, 7           # 128*i
    slli    a0, a0, 1           # 2*i
    lui     t1, %hi(quiz_states)
    add     a0, a0, t0
    addi    t1, t1, %lo(quiz_states)
    add     a0, a0, t1
    ret
    .size quiz_slot, .-quiz_slot

    .globl quiz_state_copy
    .type quiz_state_copy, @function
quiz_state_copy:                # element dst = element src, dst = a0, src = a1 (even)
    beq     a0, a1, .Lcopy_done
    slli    t0, a0, 7
    slli    t1, a1, 7
    slli    a0, a0, 1
    slli    a1, a1, 1
    add     a0, a0, t0
    add     a1, a1, t1
    lui     t0, %hi(quiz_states)
    addi    t0, t0, %lo(quiz_states)
    add     a0, a0, t0          # destination address
    add     a1, a1, t0          # source address
    addi    t0, a0, 128         # end of the word-aligned part
.Lcopy_words:
    lw      t1, 0(a1)
    lw      t2, 4(a1)
    lw      t3, 8(a1)
    lw      t4, 12(a1)
    lw      t5, 16(a1)
    lw      t6, 20(a1)
    lw      a2, 24(a1)
    lw      a3, 28(a1)
    sw      t1, 0(a0)
    sw      t2, 4(a0)
    sw      t3, 8(a0)
    sw      t4, 12(a0)
    sw      t5, 16(a0)
    sw      t6, 20(a0)
    sw      a2, 24(a0)
    sw      a3, 28(a0)
    addi    a1, a1, 32
    addi    a0, a0, 32
    bne     a0, t0, .Lcopy_words
    lhu     t1, 0(a1)           # exactly the final two bytes
    sh      t1, 0(a0)
.Lcopy_done:
    ret
    .size quiz_state_copy, .-quiz_state_copy

    .globl quiz_mul16
    .type quiz_mul16, @function
quiz_mul16:                     # a0 = a * b, a = a0, b = a1 from -4096 to 4096
    srai    t0, a1, 31
    xor     a1, a1, t0
    xor     a0, a0, t0
    sub     a1, a1, t0          # nonnegative multiplier
    sub     a0, a0, t0          # transfer its sign to the multiplicand
    mv      t0, a0
    li      a0, 0
    beqz    a1, .Lnn_mul_done
.Lnn_mul_loop:
    andi    t1, a1, 1
    andi    t2, a1, 2
    beqz    t1, .Lnn_mul_bit1
    add     a0, a0, t0
.Lnn_mul_bit1:
    beqz    t2, .Lnn_mul_next
    slli    t3, t0, 1
    add     a0, a0, t3
.Lnn_mul_next:
    srli    a1, a1, 2
    slli    t0, t0, 2
    bnez    a1, .Lnn_mul_loop
.Lnn_mul_done:
    ret
    .size quiz_mul16, .-quiz_mul16

    .globl quiz_net
    .type quiz_net, @function
quiz_net:                       # a0 = the sine of u in Q4.12, u = a0, tables at a1
    addi    sp, sp, -32
    sw      ra, 28(sp)
    sw      s0, 24(sp)
    sw      s1, 20(sp)
    sw      s2, 16(sp)
    sw      s3, 12(sp)
    sw      s4, 8(sp)
    sw      s5, 4(sp)
    mv      s0, a0              # network input u
    mv      s1, a1              # pointer to current W[j]
    addi    s2, a1, 50          # activation table base
    lh      s3, 48(a1)          # output bias B2
    addi    s5, a1, 16          # end of W array
    slli    s3, s3, 12          # keep accumulator in Q24
.Lnet_neuron:
    lh      a0, 0(s1)           # W[j]
    mv      a1, s0
    jal     ra, quiz_mul16
    lh      t0, 16(s1)          # B[j]
    srai    a0, a0, 12
    add     t0, t0, a0          # z = floor(W[j]*u/4096) + B[j]

    lui     t1, 4               # 16384: shift activation domain by +4
    add     t0, t0, t1
    bge     t0, zero, .Lnet_cap_high
    li      t0, 0
.Lnet_cap_high:
    li      t1, 32767
    bge     t1, t0, .Lnet_interpolate
    mv      t0, t1

.Lnet_interpolate:
    srli    t1, t0, 10          # table index i
    andi    a1, t0, 1023        # fractional position f
    slli    t1, t1, 1
    add     t1, s2, t1
    lh      s4, 0(t1)           # TAB[i]
    lh      a0, 2(t1)           # TAB[i+1]
    sub     a0, a0, s4
    jal     ra, quiz_mul16
    srai    a1, a0, 10
    add     a1, a1, s4          # interpolated activation

    lh      a0, 32(s1)          # V[j]
    jal     ra, quiz_mul16
    add     s3, s3, a0          # accumulate full products
    addi    s1, s1, 2
    bne     s1, s5, .Lnet_neuron

    srai    a0, s3, 12          # convert accumulated result to Q4.12
    lw      s5, 4(sp)
    lw      s4, 8(sp)
    lw      s3, 12(sp)
    lw      s2, 16(sp)
    lw      s1, 20(sp)
    lw      s0, 24(sp)
    lw      ra, 28(sp)
    addi    sp, sp, 32
    ret
    .size quiz_net, .-quiz_net

    .globl quiz_dfs
    .type quiz_dfs, @function
quiz_dfs:                       # a0 = sum over m = n..0 of (x ^ m), n = a0, x = a1
    bnez    a0, .Ldfs_recurse
    mv      a0, a1              # dfs(0, x) = x
    ret
.Ldfs_recurse:
    addi    sp, sp, -16
    xor     t0, a1, a0          # contribution of the current level
    sw      t0, 0(sp)
    sw      ra, 12(sp)
    addi    a0, a0, -1
    jal     ra, quiz_dfs
    lw      t0, 0(sp)
    lw      ra, 12(sp)
    add     a0, a0, t0
    addi    sp, sp, 16
    ret
    .size quiz_dfs, .-quiz_dfs
