# T4 Q3: Experimental Results — CSR Serialization

## Configuration

- Assigned CSR: `mhpmcounter3`
- Test program: `software/programs/csr-serial-loop/main.S`
- Architecture: RV32IM_Zicsr
- Variants: Stall, Forward, EarlyBranch
- Loop iterations: 10
- I_WAIT = 0, D_WAIT = 0

The program selects event 1 (divider busy) with `mhpmevent3` and clears
the low and high halves of `mhpmcounter3`. There is no division in the loop.

## Disassembly

```asm
80000068 <loop>:
80000068: addi t0,t0,-1
8000006c: nop
80000070: csrr t1,mhpmcounter3
80000074: mv   t2,t1
80000078: bnez t0,80000068 <loop>
```

The disassembler displays `addi t2,t1,0` as its equivalent pseudoinstruction
`mv t2,t1`. Every variant retires the five loop instructions ten times.
All ten CSR reads and their immediate consumers return zero, as expected.

## Measured Results

The loop interval starts at the first retirement of PC `0x80000068`
and ends at the tenth retirement of PC `0x80000078`, inclusive.
It excludes setup, return, runtime code, and pipeline fill/drain outside
that interval. Each `idle n` line inside the interval contributes n cycles.

| Metric | Stall | Forward | EarlyBranch |
|---|---:|---:|---:|
| Loop retired instructions | 50 | 50 | 50 |
| CSR reads | 10 | 10 | 10 |
| Idle cycles before each CSR retirement | 2 | 2 | 2 |
| Idle cycles after each CSR retirement | 2 | 2 | 2 |
| Serialization cycles per CSR | 4 | 4 | 4 |
| Total serialization cycles (inferred hpm8) | 40 | 40 | 40 |
| Taken loop branches | 9 | 9 | 9 |
| Idle cycles after each taken branch | 2 | 2 | 1 |
| Total branch flush cycles (inferred hpm5) | 18 | 18 | 9 |
| Additional load-use stall cycles (inferred hpm4) | 0 | 0 | 0 |
| Total loop idle cycles | 58 | 58 | 49 |
| Measured loop cycles | 108 | 108 | 99 |
| Predicted loop CPI | 2.16 | 2.16 | 1.98 |
| Measured loop CPI | 2.16 | 2.16 | 1.98 |
| Whole-program cycles | 192 | 177 | 161 |
| Whole-program instret | 88 | 88 | 88 |
| Whole-program exit code | 0 | 0 | 0 |

The HPM event classifications above are inferred from the retirement
gaps, the instruction sequence, and the pipeline control logic. The
experiment does not directly sample hpm4, hpm5, or hpm8.

## Retirement Evidence

The following excerpt is from the first loop iteration of
`t4-q3-Stall-retire.log`, with unrelated fields omitted for readability:

```text
pc=80000068 inst=fff28293 next=8000006c rd=5 val=00000009
pc=8000006c inst=00000013 next=80000070 rd=0 val=00000000
idle 2
pc=80000070 inst=b0302373 next=80000074 rd=6 val=00000000
idle 2
pc=80000074 inst=00030393 next=80000078 rd=7 val=00000000
pc=80000078 inst=fe0298e3 next=80000068 rd=0 val=00000000
idle 2
pc=80000068 inst=fff28293 next=8000006c rd=5 val=00000008
```

Every CSR read has exactly two idle cycles before it and two after it
on all three variants. The branch returns to the loop head nine times
and falls through to `0x8000007c` on the tenth iteration. Forward has
the same two-cycle taken-branch gap as Stall, while EarlyBranch has a
one-cycle gap.

## Explanation

A CSR instruction is serializing. It cannot leave ID while an older
instruction is still valid in EX or MEM. In this loop, the preceding
NOP and decrement occupy those stages, causing two wait cycles.
The younger instruction cannot leave ID while the CSR itself is in
EX or MEM, causing another two wait cycles. After the CSR commits in
MEM, its result is available through WB and the register file's
same-cycle write-through when the consumer is allowed to issue.

The consumer waits for the CSR to commit, not merely for a register
operand to become available. Even a younger instruction that does not
use the CSR result must wait. Forwarding therefore cannot eliminate the
serialization penalty. The pipeline's bubble classification gives
serialization priority over a data hazard, so the four cycles count
as "other" rather than as a load-use stall.

The measured CPI is calculated as:

- Stall and Forward: (50 + 10 x 4 + 9 x 2) / 50 = 108 / 50 = 2.16.
- EarlyBranch: (50 + 10 x 4 + 9 x 1) / 50 = 99 / 50 = 1.98.

EarlyBranch saves nine cycles in the loop by resolving each taken
branch one stage earlier. It does not reduce CSR serialization.
The whole-program numbers additionally include runtime initialization,
the three CSR setup writes, function calls, and exit overhead; they
must not be used in place of the loop CPI.

All three measured loop CPIs match the predictions exactly.

## Evidence Files

The raw simulation and retirement logs are under
`build/logs/personal/questions/`:

- `t4-q3-Stall.log` and `t4-q3-Stall-retire.log`
- `t4-q3-Forward.log` and `t4-q3-Forward-retire.log`
- `t4-q3-EarlyBranch.log` and `t4-q3-EarlyBranch-retire.log`

Disassembly: `build/sw/mycpu/rv32im_zicsr/csr-serial-loop.dis`.

The measurements use the retirement logs; no waveform was captured for
this question. The T4 Q3 question requires measured CPI and an explanation
of serialization, unlike T4 Q2, which explicitly requires a waveform.
