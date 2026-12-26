# Assignment 3 — A RISC-V Processor in Chisel

**Roy Huang | P76151571**

Repository: [ca2026-mycpu fork](https://github.com/roywatermelon11370/ca2026-mycpu)

[TOC]

## Overview

This lab builds a RISC-V processor in five stages: single-cycle RV32I (T1), the M extension (T2), machine-mode CSR/trap/interrupt support (T3), a five-stage pipeline (T4), and an AXI4-Lite SoC (T5). The same benchmark and quiz programs are used across the cores.

The environment and Chisel Bootcamp checks passed, and `build/bootcamp.patch` was generated. The following report presents the implementation evidence, regression and mutation-test output, benchmark measurements, and personalized experiments for each stage. The verification snapshot is dated December 20–21, 2026; the later targeted experiments and source revisions are identified separately.

### Verification summary

| Task | Unit tests passed / total | Additional verification |
|---|---:|---|
| T1 — Single-cycle | 60 / 60 | ISA, programs, emulator, UART, co-simulation and lint passed |
| T2 — RV32IM | 70 / 70 | ISA, programs, emulator, UART and co-simulation passed |
| T3 — CSR and trap | 140 / 141 | ISA, programs, emulator, UART and co-simulation passed; lint and ACT4 did not pass |
| T4 — Pipeline | 37 / 44 | ISA, programs, emulator, UART and co-simulation passed for all three variants; ACT4 blocked |
| T5 — SoC | 97 / 116 | Programs, emulator and VGA passed; ISA, co-simulation, ACT4, QR and shell checks did not pass |

All five benchmark CSVs were recorded. Their overlapping data fields agree with the task README tables (see each benchmark section). Measurement records exist for all fifteen personalized questions, although T1 Q2 has no retained corrected-run simulation result. The T3/T4 source revision on December 26 has not been followed by a retained complete passing regression.


### Development and prediction history

The initial implementation was committed as [`e0681c0`](https://github.com/roywatermelon11370/ca2026-mycpu/commit/e0681c0e1c3295c1edb596a07b284fc024883814). The predictions/plans through T5 Q1 were committed as [`b31119b`](https://github.com/roywatermelon11370/ca2026-mycpu/commit/b31119b9a25c30fec91da5be86cf971b04a24ed9); the second T1 Q1 prediction file was added in [`fc33d0e`](https://github.com/roywatermelon11370/ca2026-mycpu/commit/fc33d0e8cae42e9efb618ebdfeb71a1332055017). The later T3 interrupt-eligibility and T4 memory-request update is [`004a720`](https://github.com/roywatermelon11370/ca2026-mycpu/commit/004a72096f6e86a21143567f361ca8a428119eef). T5 Q2 and Q3 predictions were added in [`51ae267`](https://github.com/roywatermelon11370/ca2026-mycpu/commit/51ae2676209c9400e0cb2118dd7aeebe89170563) and [`f26de98`](https://github.com/roywatermelon11370/ca2026-mycpu/commit/f26de98fa7d830c7059ce6d3ed5aac080b6776b9).

```text
f26de98 2026-12-26 16:18:25 +0800 Add T5 Q3 prediction
51ae267 2026-12-26 15:31:03 +0800 Add T5 Q2 prediction
fc33d0e 2026-12-24 17:23:32 +0800 Add T1 Q1 second divider prediction
b31119b 2026-12-20 16:54:10 +0800 Complete T1Q1 to T5Q1 markdown
```

Prediction links refer to fixed commits. At the time of this report snapshot, the separate measurement records, waveforms and custom experiment sources have not yet been included in a measurement commit. The commit history is evidence of the recorded local sequence, not independent evidence of remote receipt times.

| Environment check | Archived result |
|---|---|
| make check-deps | PASS |
| make check-bootcamp | PASS |
| make my-params | PASS |
| make bootcamp-patch | PASS |

## T1 — Single-Cycle RV32I

### Implementation and evidence

The single-cycle processor connects fetch, decode, execute, memory access and write-back. Architectural state must change only when an instruction completes.

#### Exercise 1.3 — Jump link selection (bug fix)

The original decoder selected the link write-back source for JAL only, although JALR also writes the return address to rd. The corrected selection covers both.

[InstructionDecode.scala, lines 99](https://github.com/roywatermelon11370/ca2026-mycpu/blob/e0681c0e1c3295c1edb596a07b284fc024883814/1-single-cycle/src/main/scala/mycpu/singlecycle/InstructionDecode.scala#L99)

```scala
  d.rd_source := Mux(d.load, RdSource.Load, Mux(d.jal || d.jalr, RdSource.Link, RdSource.Alu))
```

The saved decode spec passed its check of RV32I flags, register fields and write-back sources. The quicksort log below shows a linking JAL and its target. The JALR-specific pre-fix failure and waveform are not retained, so this is not claimed as a direct JALR failure reproduction.

#### Exercises 1.7, 1.8 and 1.10 — Response routing, write-back and retirement

DataBus previously used request-valid as response-valid for a selected device. A response must instead follow that device's response handshake. The write-back stage likewise requires a committing instruction, a register-writing operation and rd other than x0.

[DataBus.scala, lines 46–47](https://github.com/roywatermelon11370/ca2026-mycpu/blob/e0681c0e1c3295c1edb596a07b284fc024883814/1-single-cycle/src/main/scala/mycpu/singlecycle/DataBus.scala#L46-L47)

```scala
    io.core.resp.valid := Mux1H(select, io.devices.map(_.resp.valid))
    io.core.resp.bits  := Mux1H(select, io.devices.map(_.resp.bits))
```

[WriteBack.scala, lines 44–48](https://github.com/roywatermelon11370/ca2026-mycpu/blob/e0681c0e1c3295c1edb596a07b284fc024883814/1-single-cycle/src/main/scala/mycpu/singlecycle/WriteBack.scala#L44-L48)

```scala
  val changes = io.commit && io.rd_write && (io.rd =/= 0.U)

  io.reg_wen      := changes
  io.reg_wdata    := value
  io.retire_rd    := Mux(changes, io.rd, 0.U)
```

The following actual records are the end of T1 Q2:

```text
pc=80000038 inst=158000ef next=80000190 rd=1 val=8000003c mem=- csr=- trap=- halt=0 mip=-
pc=80000190 inst=fe010113 next=80000194 rd=2 val=803fffe0 mem=- csr=- trap=- halt=0 mip=-
pc=80000194 inst=00912a23 next=80000194 rd=0 val=00000000 mem=- csr=- trap=- halt=5 mip=-
idle 1
end cycles=820 instret=819 halt=5
```

The first call writes ra=0x8000003C. The next instruction decrements sp by 32 to 0x803FFFE0. The store then accesses 0x803FFFF4 outside the assigned RAM window, returns BadAddress, leaves memory and any destination register unchanged and does not advance PC. The saved unmapped-address and halt specs separately check the bus/error contract. The original pre-fix test-cycle failure for each bug is not preserved.

Other source: [CPU.scala](https://github.com/roywatermelon11370/ca2026-mycpu/blob/f26de98fa7d830c7059ce6d3ed5aac080b6776b9/1-single-cycle/src/main/scala/mycpu/singlecycle/CPU.scala) and [MemoryAccess.scala](https://github.com/roywatermelon11370/ca2026-mycpu/blob/f26de98fa7d830c7059ce6d3ed5aac080b6776b9/1-single-cycle/src/main/scala/mycpu/singlecycle/MemoryAccess.scala).

### Public verification

Saved batch: `build/logs/20261220-121426/` (Dec 20–21), before the Dec 26 T3/T4 revision.

| Command | Archived status |
|---|---|
| `make -C 1-single-cycle test` | PASS |
| `make -C 1-single-cycle test-riscv-tests` | PASS |
| `make -C 1-single-cycle test-programs` | PASS |
| `make -C 1-single-cycle check-rv32emu` | PASS |
| `make -C 1-single-cycle check-uart` | PASS |
| `make -C 1-single-cycle cosim-programs` | PASS |
| `make -C 1-single-cycle lint` | PASS |

Exact `make test` summary:

```text
[info] Tests: succeeded 60, failed 0, canceled 0, ignored 0, pending 0
```

#### Mutation tests (expected failures)

The following saved injected-defect tests are expected to fail. The actual summaries show the recorded test failures.

| Command | Actual unit-test summary |
|---|---|
| `make -C 1-single-cycle test-riscv-tests MUTANT=load-unsigned` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 1-single-cycle test-riscv-tests MUTANT=lui-bit31` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 1-single-cycle test-riscv-tests MUTANT=sra` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 1-single-cycle test-riscv-tests MUTANT=store-word` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 1-single-cycle test-riscv-tests MUTANT=unsigned-cmp` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |

<details>
<summary>Command-produced output excerpts</summary>

**`make -C 1-single-cycle test`**

```text
[info]   + rv32ui: 40 of 40 passed 
[info] Total number of tests run: 60
[info] Tests: succeeded 60, failed 0, canceled 0, ignored 0, pending 0
[info] All tests passed.
```

**`make -C 1-single-cycle test-riscv-tests`**

```text
[info]   + rv32ui: 40 of 40 passed 
[info] Total number of tests run: 1
[info] Tests: succeeded 1, failed 0, canceled 0, ignored 0, pending 0
[info] All tests passed.
```

**`make -C 1-single-cycle test-programs`**

```text
check-model (expected): PASS (16 programs, T1, rv32i)
```

**`make -C 1-single-cycle check-rv32emu`**

```text
check-model (rv32emu): PASS (16 programs, T1, rv32i)
```

**`make -C 1-single-cycle check-uart`**

```text
check-model (uart): PASS
```

**`make -C 1-single-cycle cosim-programs`**

```text
[info] PASS fibonacci: 2554443 records in 2554443 cycles (0 without a record) agree with the golden model, exit 0
[info] PASS quicksort: 31237 records in 31237 cycles (0 without a record) agree with the golden model, exit 0
[... 5 intervening program-result lines omitted; see original log ...]
[info] PASS quiz-nn: 5862291 records in 5862291 cycles (0 without a record) agree with the golden model, exit 0
[info] PASS quiz-enc: 5871801 records in 5871801 cycles (0 without a record) agree with the golden model, exit 0
```

**`make -C 1-single-cycle lint`**

```text
make: Entering directory '/mnt/c/Projects/CA_HW3/ca2026-mycpu/1-single-cycle'
  LINT     /mnt/c/Projects/CA_HW3/ca2026-mycpu/build/t1/gen/SimTop.sv: no warnings
make: Leaving directory '/mnt/c/Projects/CA_HW3/ca2026-mycpu/1-single-cycle'
```

</details>

### Quiz 4 — RV32I assembly

The four sets of routines were implemented and checked for the base ISA: [quiz-arith](https://github.com/roywatermelon11370/ca2026-mycpu/blob/e0681c0e1c3295c1edb596a07b284fc024883814/software/programs/quiz-arith/routines.S), [quiz-enc](https://github.com/roywatermelon11370/ca2026-mycpu/blob/e0681c0e1c3295c1edb596a07b284fc024883814/software/programs/quiz-enc/routines.S), [quiz-nn](https://github.com/roywatermelon11370/ca2026-mycpu/blob/e0681c0e1c3295c1edb596a07b284fc024883814/software/programs/quiz-nn/routines.S), [quiz-sine](https://github.com/roywatermelon11370/ca2026-mycpu/blob/e0681c0e1c3295c1edb596a07b284fc024883814/software/programs/quiz-sine/routines.S). Saved T1 quiz score: 82.6/100.

| Routine | Measured cycles | Base | Best | Compiled C | Result |
|---|---:|---:|---:|---:|---|
| mulu | 14141 | 17497 | 12649 | 34119 | base |
| udivmod | 20018 | 32964 | 18993 | 51132 | base |
| mk_b | 3837 | 4413 | 3645 | 3837 | correct |
| rank | 1534 | 3262 | 1534 | 14398 | best |
| mul16 | 6793 | 21694 | 6521 | 34134 | best |
| sinq | 37291 | 79538 | 28492 | 147543 | base |

The measured arithmetic and sine routines beat the compiled baseline but not always the best reference. Some encoders match the compiled cost and therefore receive correctness rather than speed credit. These are recorded measurements, not invented before/after optimization results.

<details>
<summary>Saved T1 quiz log</summary>

```text
make: Entering directory '/mnt/c/Projects/CA_HW3/ca2026-mycpu/1-single-cycle'
quiz on task 1 (model t1)

quiz-arith: quiz-check: quiz-arith: RV32I only, 6 routines defined
  routine        result        insn    cycles    CPI  target (base/best/compiled)  points
  mulu           base         14141     14141   1.00  17497/12649/34119 cycles       3.4
  qmul15         base         16306     16306   1.00  19045/12946/98786 cycles       3.4
  udivmod        base         20018     20018   1.00  32964/18993/51132 cycles       3.4
  isqrt          base         13461     13461   1.00  17446/12040/28798 cycles       3.4
  smin           correct       1150      1150   1.00  1150/474/474 cycles            2.3 *
  clz5           base          3030      3030   1.00  3395/2295/32254 cycles         3.4
  * the compiled C already reaches the reference here: correctness alone, half a share

quiz-enc: quiz-check: quiz-enc: RV32I only, 5 routines defined
  routine        result        insn    cycles    CPI  target (base/best/compiled)  points
  mk_i           correct       1917      1917   1.00  2109/1917/1917 cycles          3.6 *
  mk_s           correct       2685      2685   1.00  3069/2493/2493 cycles          3.6 *
  mk_b           correct       3837      3837   1.00  4413/3645/3837 cycles          3.6
  mk_j           correct       3261      3261   1.00  3837/2685/3261 cycles          3.6
  mk_u           correct       1149      1149   1.00  1341/1149/1149 cycles          3.6 *
  * the compiled C already reaches the reference here: correctness alone, half a share

quiz-nn: quiz-check: quiz-nn: RV32I only, 6 routines defined
  routine        result        insn    cycles    CPI  target (base/best/compiled)  points
  rank           best          1534      1534   1.00  3262/1534/14398 cycles         4.2
  slot           best          1342      1342   1.00  1726/1342/10558 cycles         4.2
  state_copy     best         15910     15910   1.00  38398/15358/53566 cycles       4.2
  mul16          best          6793      6793   1.00  21694/6521/34134 cycles        4.2
  net            base        302040    302040   1.00  572352/253997/450075 cycles    3.1
  dfs            best         52762     52762   1.00  80776/52762/57111 cycles       4.2

quiz-sine: quiz-check: quiz-sine: RV32I only, 4 routines defined
  routine        result        insn    cycles    CPI  target (base/best/compiled)  points
  f32_to_bf16    best          1532      1532   1.00  1532/1532/2888 cycles          7.1
  fold           correct       2495      2495   1.00  2301/2111/2204 cycles          3.6 *
  mulq15         base          6882      6882   1.00  12788/6391/23458 cycles        5.4
  sinq           base         37291     37291   1.00  79538/28492/147543 cycles      5.4
  * the compiled C already reaches the reference here: correctness alone, half a share

quiz score on task 1: 82.6 / 100
make: Leaving directory '/mnt/c/Projects/CA_HW3/ca2026-mycpu/1-single-cycle'
```

</details>

### Benchmark report

Recorded source: `build/bench/t1.csv`. Timed-region cycles/instret differ from whole-run and HPM counters.

| Variant | Architecture | Benchmark | Cycles | Instret | CPI | Exit |
|---|---|---|---:|---:|---:|---:|
| single-cycle | rv32i | dhrystone | 244583 | 244582 | 1.000 | 0 |
| single-cycle | rv32i | duremark | 1909742 | 1909844 | 1.000 | 0 |
| single-cycle | rv32i | qrcode-table-L | 1071315 | 1071306 | 1.000 | 0 |

<details>
<summary>Original benchmark CSV (10 rows)</summary>

```csv
task,variant,arch,benchmark,cycles,instret,cpi,score,score_unit,run_cycles,run_instret,run_cpi,exit
T1,single-cycle,rv32i,dhrystone,244583,244582,1.000,1163,DMIPS/MHz*1000,276699,276699,1.000,0
T1,single-cycle,rv32i,duremark,1909742,1909844,1.000,10472,DureMark/MHz*1000,1940413,1940413,1.000,0
T1,single-cycle,rv32i,qrcode-table-L,1071315,1071306,1.000,-,-,5569372,5569372,1.000,0
T1,single-cycle,rv32i,qrcode-table-M,1061134,1061125,1.000,-,-,5569372,5569372,1.000,0
T1,single-cycle,rv32i,qrcode-table-Q,1455952,1455943,1.000,-,-,5569372,5569372,1.000,0
T1,single-cycle,rv32i,qrcode-table-H,1881639,1881630,1.000,-,-,5569372,5569372,1.000,0
T1,single-cycle,rv32i,qrcode-bitwise-L,1136205,1136196,1.000,-,-,5951223,5951223,1.000,0
T1,single-cycle,rv32i,qrcode-bitwise-M,1170105,1170096,1.000,-,-,5951223,5951223,1.000,0
T1,single-cycle,rv32i,qrcode-bitwise-Q,1576484,1576475,1.000,-,-,5951223,5951223,1.000,0
T1,single-cycle,rv32i,qrcode-bitwise-H,1972512,1972503,1.000,-,-,5951223,5951223,1.000,0
```

</details>

**Reference comparison.** The archived CSV contains 10 rows. All 10 matching rows in the [task README reference table](https://github.com/roywatermelon11370/ca2026-mycpu/blob/f26de98fa7d830c7059ce6d3ed5aac080b6776b9/1-single-cycle/README.md) agree with the CSV across all 50 directly comparable data cells (zero mismatches). The comparison includes all rows of this CSV.

### Personalized questions

#### Q1 — The UART as Console

Original file: [b31119b — original prediction/plan](https://github.com/roywatermelon11370/ca2026-mycpu/blob/b31119b9a25c30fec91da5be86cf971b04a24ed9/notes/t1-q1.md). Measurement source: `notes/t1-q1-results.md`.

**Prediction comparison:** the committed prediction expects no hardware stall and CPI=1. The frame time at divider 41 is 410 cycles. Both observed runs have cycles=instret. Total extra instructions arise from polling the UART status and executing condition/branch instructions. The first prediction does not quantify the total extra cycles. The [second-divider prediction commit](https://github.com/roywatermelon11370/ca2026-mycpu/commit/fc33d0e8cae42e9efb618ebdfeb71a1332055017) contains divider 64, but its numerical fields remain empty; 154099 is a measurement, not a valid pre-run prediction.

Direct TXDATA writes without polling could encounter a full FIFO. The memory handshake should hold the instruction until accepted, adding hardware wait cycles without additional retirements. Exercises 1.6, 1.7 and 1.8/1.10 enforce request/response, bus routing and commit behavior. This direct-write behavior is a design prediction, not a separately measured run.

##### Configuration

- Program: `strings`, RV32I, UART console (`CONSOLE_UART=1`)
- Assigned `UART_DIVIDER`: 41
- Second `UART_DIVIDER`: 64
- SimCtrl comparison value from the task README: 33,624 cycles and instructions

##### Commands

```bash
make -C software strings CONSOLE_UART=1 BUILD=../build/uart
make -C 1-single-cycle sim UART_DIVIDER=41 ELF=../build/uart/sw/mycpu/rv32i/strings.elf
make -C 1-single-cycle sim UART_DIVIDER=64 ELF=../build/uart/sw/mycpu/rv32i/strings.elf
```

##### Measurements

| Console | UART divider | Cycles | Instret | CPI |
|---|---:|---:|---:|---:|
| SimCtrl (README reference) | – | 33624 | 33624 | 1.000 |
| UART (assigned) | 41 | 106597 | 106597 | 1.000 |
| UART (second) | 64 | 154099 | 154099 | 1.000 |

| Comparison | Additional cycles | Additional instructions |
|---|---:|---:|
| Divider 41 vs. SimCtrl | 72973 | 72973 |
| Divider 64 vs. SimCtrl | 120475 | 120475 |
| Divider 64 vs. Divider 41 | 47502 | 47502 |

The second run takes approximately 44.56% more cycles than the first.
Both UART runs produced the same strings output and checksum `0x8d1ff097`.
The reported cycle and instruction counts are equal in all three cases.

##### Evidence

- `build/logs/personal/questions/t1-q1.log`
- `build/logs/personal/questions/t1-q1-second-64.log`

#### Q2 — A Smaller RAM

Original file: [b31119b — original prediction/plan](https://github.com/roywatermelon11370/ca2026-mycpu/blob/b31119b9a25c30fec91da5be86cf971b04a24ed9/notes/t1-q2.md). Measurement source: `notes/t1-q2-results.md`.

**Prediction comparison:** the original predicts sw s1,20(sp) at 0x803FFFF4, BadAddress and exit 69; the original run matches. The independently linked 1 MiB ELF was built, but no corrected-run simulation output is retained. The follow-up command below is documented for reproducibility, not presented as a measurement:
```bash
make -C 1-single-cycle sim RAM_BYTES=1048576 \
    ELF=../build/t1-q2-fixed/sw/mycpu/rv32i/quicksort.elf \
    SIM_ARGS="+retire-log=$(pwd)/build/logs/personal/questions/t1-q2-fixed-retire.log"
```

##### Configuration and original run

- Program: `quicksort`, RV32I
- Assigned `RAM_BYTES`: 1048576 (1 MiB)
- Original software linker RAM length: 4 MiB

```bash
make -C software quicksort ARCH=rv32i
make -C 1-single-cycle sim RAM_BYTES=1048576 \
    ELF=../build/sw/mycpu/rv32i/quicksort.elf \
    SIM_ARGS="+retire-log=$(pwd)/build/logs/personal/questions/t1-q2-retire.log"
```

| Metric | Observed result |
|---|---|
| Simulator halt cause | 5 (`bad-address`) |
| Faulting PC | `0x80000194` |
| Cycles | 820 |
| Instret | 819 |
| Simulator exit code | 69 |
| Make exit code | 2 |

Simulator output:

```text
sim: halted: cause=5 (bad-address) pc=0x80000194 cycles=820 instret=819
make: *** [../sim/task.mk:184: sim] Error 69
```

Final retire-log records:

```text
pc=80000190 inst=fe010113 next=80000194 rd=2 val=803fffe0 mem=- csr=- trap=- halt=0 mip=-
pc=80000194 inst=00912a23 next=80000194 rd=0 val=00000000 mem=- csr=- trap=- halt=5 mip=-
idle 1
end cycles=820 instret=819 halt=5
```

The final instruction is `sw s1, 20(sp)` and its effective address is
`0x803FFFE0 + 20 = 0x803FFFF4`, outside the assigned physical RAM range.

##### Corrected software build

An independent linker script was prepared at `build/t1-q2-fixed/link.ld`
and its RAM length was changed from `4M` to `1M`. The original
`software/runtime/link.ld` remains at `4M`.

The generated `quicksort.map` verifies the new configuration:

| Symbol or region | Original | Corrected build |
|---|---|---|
| RAM origin | `0x80000000` | `0x80000000` |
| Linker RAM length | `0x00400000` | `0x00100000` |
| `__stack_top` | `0x80400000` | `0x80100000` |
| `__heap_end` | `0x803F0000` | `0x800F0000` |

The corrected ELF was successfully built at:
`build/t1-q2-fixed/sw/mycpu/rv32i/quicksort.elf`.

**Follow-up simulation:** no saved output for the corrected execution was
found. The corrected ELF and map are verified, but the new simulator
exit status and cycle/instruction counts still need saved evidence.

##### Evidence

- `build/logs/personal/questions/t1-q2.log`
- `build/logs/personal/questions/t1-q2-retire.log`
- `build/t1-q2-fixed/sw/mycpu/rv32i/quicksort.map`

#### Q3 — Counting Loops

Original file: [b31119b — original prediction/plan](https://github.com/roywatermelon11370/ca2026-mycpu/blob/b31119b9a25c30fec91da5be86cf971b04a24ed9/notes/t1-q3.md). Measurement source: `notes/t1-q3-results.md`.

**Prediction comparison:** the original file gives C(N)=AN+B but leaves the coefficients and counter explanation incomplete. A=489 and B=83 below are post-measurement derivations, not pre-run numerical predictions.

**Counter reads (1900 loops):** actual low-half SimCtrl reads from the retire log:

| Zero-based record/cycle | Address | Counter value |
|---:|---|---:|
| 11051 | 0x10001008 (CYCLE) | 0x00002B2B |
| 11091 | 0x10001010 (INSTRET) | 0x00002B53 |
| 940234 | 0x10001008 (CYCLE) | 0x000E58CA |
| 940273 | 0x10001010 (INSTRET) | 0x000E58F1 |

The startup reads are 40 records apart; the final reads are 39 apart. Therefore delta CYCLE=940234−11051=929183, delta INSTRET=940273−11091=929182. The difference is a measurement-boundary effect, not a lost retirement.

##### Configuration and commands

- Program: Dhrystone, RV32I
- Assigned loop counts: 1900 and 200

```bash
make -C software dhrystone LOOPS=1900 BUILD=../build/loops1900
make -C 1-single-cycle sim ELF=../build/loops1900/sw/mycpu/rv32i/dhrystone.elf \
    SIM_ARGS="+retire-log=$(pwd)/build/logs/personal/questions/t1-q3-retire.log"
make -C software dhrystone LOOPS=200 BUILD=../build/loops200
make -C 1-single-cycle sim ELF=../build/loops200/sw/mycpu/rv32i/dhrystone.elf
```

##### Measurements

| Metric | LOOPS=1900 | LOOPS=200 |
|---|---:|---:|
| Perf cycles | 929183 | 97883 |
| Perf instret | 929182 | 97882 |
| Reported cycles/loop | 489 | 489 |
| DMIPS/MHz × 1000 | 1163 | 1162 |
| Total cycles | 961971 | 129518 |
| Total instret | 961971 | 129518 |
| Self-check | PASS | PASS |

The difference between the two benchmark-region cycle counts is 831300
for 1700 additional loops. A linear fit to the measured region gives
489 cycles per loop and 83 fixed cycles outside the loop.

For both builds, `perf: cycles` exceeds `perf: instret` by one; the
whole-program cycle and instruction counts are equal. The retire log of
the 1900-loop run is available for inspection of the counter reads.

##### Evidence

- `build/logs/personal/questions/t1-q3-1900.log`
- `build/logs/personal/questions/t1-q3-200.log`
- `build/logs/personal/questions/t1-q3-retire.log`

## T2 — RV32IM and the Iterative Divider

### Implementation and evidence

T2 adds multiply/divide decode and execute paths. The divider accepts a request, performs setup and restoring iterations, and exposes the result only when complete.

#### Exercise 2.3 — Restoring division

[Divider.scala, lines 187–189](https://github.com/roywatermelon11370/ca2026-mycpu/blob/e0681c0e1c3295c1edb596a07b284fc024883814/2-rv32im/src/main/scala/mycpu/rv32im/Divider.scala#L187-L189)

```scala
  val shifted = Cat(remainder, quotient(31))
  val difference = shifted - divisor.pad(33)
  val fits = !difference(32)
```

In Q3 the operands are 0x22 and 1. At setup (25518 ps), quotient=0x22 and remainder=0. The highest bit of 0x22 is zero; the shifted remainder is 0 and less than 1, so no subtraction is retained and the first quotient becomes 0x44. The next iteration repeats the same decision, producing 0x88. The captured register values at 25520 and 25522 ps agree with this calculation.

#### Exercises 2.5 and 2.6 — Divider handshake and stall (bug fix)

[Execute.scala, lines 102–103](https://github.com/roywatermelon11370/ca2026-mycpu/blob/e0681c0e1c3295c1edb596a07b284fc024883814/2-rv32im/src/main/scala/mycpu/rv32im/Execute.scala#L102-L103)

```scala
  io.done := !io.m.div || divider.io.resp.valid
  if (mutant.contains(Execute.NoDivStall)) io.done := true.B
```

The original done condition used request-ready, not response-valid. At cycle 8626 the selected Q3 request is accepted. The PC stays 0x80000DA4 and register-write enable is zero through cycle 8659. At cycle 8660 the response becomes valid, write-enable becomes one, and the division retires:

```text
idle 34
pc=80000da4 inst=031dcdb3 next=80000da8 rd=27 val=00000022 mem=- csr=- trap=- halt=0 mip=-
```

If completes did not wait for execute, PC or write-back could advance before the valid result. The saved hold-PC/register/data-port and retire-once spec directly tests that contract; the recorded no-div-stall mutant fails the ISA test. This is a predicted fault mechanism, not a new mutant waveform.

Related files: [Decode.scala](https://github.com/roywatermelon11370/ca2026-mycpu/blob/f26de98fa7d830c7059ce6d3ed5aac080b6776b9/2-rv32im/src/main/scala/mycpu/rv32im/Decode.scala) and [Multiplier.scala](https://github.com/roywatermelon11370/ca2026-mycpu/blob/f26de98fa7d830c7059ce6d3ed5aac080b6776b9/2-rv32im/src/main/scala/mycpu/rv32im/Multiplier.scala).

### Public verification

Saved batch: `build/logs/20261220-121426/` (Dec 20–21), before the Dec 26 T3/T4 revision.

| Command | Archived status |
|---|---|
| `make -C 2-rv32im test` | PASS |
| `make -C 2-rv32im test-riscv-tests` | PASS |
| `make -C 2-rv32im test-programs` | PASS |
| `make -C 2-rv32im check-rv32emu` | PASS |
| `make -C 2-rv32im check-uart` | PASS |
| `make -C 2-rv32im cosim-programs` | PASS |

Exact `make test` summary:

```text
[info] Tests: succeeded 70, failed 0, canceled 0, ignored 0, pending 0
```

#### Mutation tests (expected failures)

The following saved injected-defect tests are expected to fail. The actual summaries show the recorded test failures.

| Command | Actual unit-test summary |
|---|---|
| `make -C 2-rv32im test-riscv-tests MUTANT=mulh-unsigned` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 2-rv32im test-riscv-tests MUTANT=no-div-stall` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 2-rv32im test-riscv-tests MUTANT=no-sign-fix` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 2-rv32im test-riscv-tests MUTANT=sra` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |

<details>
<summary>Command-produced output excerpts</summary>

**`make -C 2-rv32im test`**

```text
[info]   + rv32ui: 40 of 40 passed 
[info]   + rv32um: 8 of 8 passed 
[info] Total number of tests run: 70
[info] Tests: succeeded 70, failed 0, canceled 0, ignored 0, pending 0
[info] All tests passed.
```

**`make -C 2-rv32im test-riscv-tests`**

```text
[info]   + rv32ui: 40 of 40 passed 
[info]   + rv32um: 8 of 8 passed 
[info] Total number of tests run: 1
[info] Tests: succeeded 1, failed 0, canceled 0, ignored 0, pending 0
[info] All tests passed.
```

**`make -C 2-rv32im test-programs`**

```text
check-model (expected): PASS (16 programs, T2, rv32im)
```

**`make -C 2-rv32im check-rv32emu`**

```text
check-model (rv32emu): PASS (16 programs, T2, rv32im)
```

**`make -C 2-rv32im check-uart`**

```text
check-model (uart): PASS
```

**`make -C 2-rv32im cosim-programs`**

```text
[info] PASS quicksort: 25606 records in 26150 cycles (544 without a record) agree with the golden model, exit 0
[info] PASS sb: 10037 records in 14661 cycles (4624 without a record) agree with the golden model, exit 0
[... 9 intervening program-result lines omitted; see original log ...]
[info] PASS fibonacci: 2552640 records in 2552640 cycles (0 without a record) agree with the golden model, exit 0
[info] PASS jit: 792 records in 792 cycles (0 without a record) agree with the golden model, exit 42
```

</details>

### Benchmark report

Recorded source: `build/bench/t2.csv`. Timed-region cycles/instret differ from whole-run and HPM counters.

| Variant | Architecture | Benchmark | Cycles | Instret | CPI | Exit |
|---|---|---|---:|---:|---:|---:|
| div34 | rv32i | dhrystone | 244583 | 244582 | 1.000 | 0 |
| div34 | rv32i | duremark | 1909742 | 1909844 | 1.000 | 0 |
| div34 | rv32i | qrcode-table-L | 1071315 | 1071306 | 1.000 | 0 |
| div34 | rv32im | dhrystone | 243083 | 243082 | 1.000 | 0 |
| div34 | rv32im | duremark | 921043 | 921145 | 1.000 | 0 |
| div34 | rv32im | qrcode-table-L | 722306 | 630123 | 1.146 | 0 |
| div66 | rv32im | dhrystone | 243083 | 243082 | 1.000 | 0 |
| div66 | rv32im | duremark | 921043 | 921145 | 1.000 | 0 |
| div66 | rv32im | qrcode-table-L | 809058 | 630123 | 1.284 | 0 |

<details>
<summary>Original benchmark CSV (30 rows)</summary>

```csv
task,variant,arch,benchmark,cycles,instret,cpi,score,score_unit,run_cycles,run_instret,run_cpi,exit
T2,div34,rv32i,dhrystone,244583,244582,1.000,1163,DMIPS/MHz*1000,276699,276699,1.000,0
T2,div34,rv32i,duremark,1909742,1909844,1.000,10472,DureMark/MHz*1000,1940413,1940413,1.000,0
T2,div34,rv32i,qrcode-table-L,1071315,1071306,1.000,-,-,5569372,5569372,1.000,0
T2,div34,rv32i,qrcode-table-M,1061134,1061125,1.000,-,-,5569372,5569372,1.000,0
T2,div34,rv32i,qrcode-table-Q,1455952,1455943,1.000,-,-,5569372,5569372,1.000,0
T2,div34,rv32i,qrcode-table-H,1881639,1881630,1.000,-,-,5569372,5569372,1.000,0
T2,div34,rv32i,qrcode-bitwise-L,1136205,1136196,1.000,-,-,5951223,5951223,1.000,0
T2,div34,rv32i,qrcode-bitwise-M,1170105,1170096,1.000,-,-,5951223,5951223,1.000,0
T2,div34,rv32i,qrcode-bitwise-Q,1576484,1576475,1.000,-,-,5951223,5951223,1.000,0
T2,div34,rv32i,qrcode-bitwise-H,1972512,1972503,1.000,-,-,5951223,5951223,1.000,0
T2,div34,rv32im,dhrystone,243083,243082,1.000,1170,DMIPS/MHz*1000,272217,270653,1.006,0
T2,div34,rv32im,duremark,921043,921145,1.000,21714,DureMark/MHz*1000,941560,938432,1.003,0
T2,div34,rv32im,qrcode-table-L,722306,630123,1.146,-,-,3704176,3205294,1.156,0
T2,div34,rv32im,qrcode-table-M,730274,637717,1.145,-,-,3704176,3205294,1.156,0
T2,div34,rv32im,qrcode-table-Q,959320,825487,1.162,-,-,3704176,3205294,1.156,0
T2,div34,rv32im,qrcode-table-H,1200144,1023199,1.173,-,-,3704176,3205294,1.156,0
T2,div34,rv32im,qrcode-bitwise-L,787187,695004,1.133,-,-,4086062,3587112,1.139,0
T2,div34,rv32im,qrcode-bitwise-M,839236,746679,1.124,-,-,4086062,3587112,1.139,0
T2,div34,rv32im,qrcode-bitwise-Q,1079847,946014,1.141,-,-,4086062,3587112,1.139,0
T2,div34,rv32im,qrcode-bitwise-H,1291021,1114076,1.159,-,-,4086062,3587112,1.139,0
T2,div66,rv32im,dhrystone,243083,243082,1.000,1170,DMIPS/MHz*1000,273689,270653,1.011,0
T2,div66,rv32im,duremark,921043,921145,1.000,21714,DureMark/MHz*1000,944504,938432,1.006,0
T2,div66,rv32im,qrcode-table-L,809058,630123,1.284,-,-,4173866,3205316,1.302,0
T2,div66,rv32im,qrcode-table-M,817378,637717,1.282,-,-,4173866,3205316,1.302,0
T2,div66,rv32im,qrcode-table-Q,1085272,825487,1.315,-,-,4173866,3205316,1.302,0
T2,div66,rv32im,qrcode-table-H,1366672,1023199,1.336,-,-,4173866,3205316,1.302,0
T2,div66,rv32im,qrcode-bitwise-L,873939,695004,1.257,-,-,4555662,3587112,1.270,0
T2,div66,rv32im,qrcode-bitwise-M,926340,746679,1.241,-,-,4555662,3587112,1.270,0
T2,div66,rv32im,qrcode-bitwise-Q,1205799,946014,1.275,-,-,4555662,3587112,1.270,0
T2,div66,rv32im,qrcode-bitwise-H,1457549,1114076,1.308,-,-,4555662,3587112,1.270,0
```

</details>

**Reference comparison.** The archived CSV contains 30 rows. All 30 matching rows in the [task README reference table](https://github.com/roywatermelon11370/ca2026-mycpu/blob/f26de98fa7d830c7059ce6d3ed5aac080b6776b9/2-rv32im/README.md) agree with the CSV across all 150 directly comparable data cells (zero mismatches). The comparison includes all rows of this CSV.

### Personalized questions

#### Q1 — Counting Divisions

Original file: [b31119b — original prediction/plan](https://github.com/roywatermelon11370/ca2026-mycpu/blob/b31119b9a25c30fec91da5be86cf971b04a24ed9/notes/t2-q1.md). Measurement source: `notes/t2-q1-results.md`.

**Derivation:** normal division/remainder operations stall 34 or 66 cycles, and the saved divider specs distinguish the one-cycle special cases. Subtracting the two measured cycle counts gives N=(2572350−2323774)/(66−34)=7768 normal operations. On the 34-cycle model, cycles−instret=264112=7768×34, leaving no special-case stall residual. Counting the retirement encodings independently gives 7768 division/remainder instructions; no special cases are indicated. Equal results preserve the same architectural instruction sequence.

##### Configuration and commands

- Program: `qrcode`, RV32IM
- Assigned QR text: `MYCPU P76151571 956`
- Divider latencies: 34 and 66 cycles

```bash
make -C software qrcode ARCH=rv32im QR_TEXT="MYCPU P76151571 956" BUILD=../build/t2-q1
make -C 2-rv32im sim DIV_LATENCY=34 ELF=../build/t2-q1/sw/mycpu/rv32im/qrcode.elf \
    SIM_ARGS="+retire-log=$(pwd)/build/logs/personal/questions/t2-q1-retire.log"
make -C 2-rv32im sim DIV_LATENCY=66 ELF=../build/t2-q1/sw/mycpu/rv32im/qrcode.elf
```

##### Whole-program measurements

| Divider latency | Cycles | Instret | Cycles − instret |
|---|---:|---:|---:|
| 34 | 2323774 | 2059662 | 264112 |
| 66 | 2572350 | 2059662 | 512688 |
| Difference | 248576 | 0 | 248576 |

##### Per-ECC benchmark region

| ECC | Cycles (34) | Cycles (66) | Instret (both) |
|---|---:|---:|---:|
| L | 511198 | 565982 | 452981 |
| M | 517465 | 572153 | 459350 |
| Q | 521316 | 575940 | 463269 |
| H | 707011 | 788419 | 620506 |

##### Retire-log instruction count

The RV32IM instruction encodings in the 34-cycle retire log were counted:

| Instruction | Count |
|---|---:|
| DIV | 1131 |
| DIVU | 48 |
| REM | 6541 |
| REMU | 48 |
| Total | 7768 |

The difference of 248576 cycles corresponds to 7768 additional groups of
32 cycles. The 34-cycle log contains 264112 idle cycles, consistent with
7768 normal 34-cycle operations. The total instruction counts are unchanged.

##### Evidence

- `build/logs/personal/questions/t2-q1-34.log`
- `build/logs/personal/questions/t2-q1-66.log`
- `build/logs/personal/questions/t2-q1-retire.log`

#### Q2 — When Is libgcc Faster?

Original file: [b31119b — original prediction/plan](https://github.com/roywatermelon11370/ca2026-mycpu/blob/b31119b9a25c30fec91da5be86cf971b04a24ed9/notes/t2-q2.md). Measurement source: `notes/t2-q2-results.md`.

**Prediction comparison:** earlier estimates were 538000 RV32I and 535000 RV32IM timed cycles. The actual values 537983 and 534683 differ by only 3300 cycles because the Dhrystone timed region contains few divisions.

**Matched operands:** the RV32IM log records x10=5 at cycle 560220 and x19=10 at cycle 559833. At cycle 560297, divu a0,a0,s3 (PC 0x80001324) retires with x10=0. In the RV32I log, x10=5 and x11=10 are written at cycles 550916 and 550918. At 550919, JAL at 0x80001400 enters __hidden___udivsi3 (0x80002278). The return at cycle 550931 goes to 0x80001404.

| Software routine entry | Return instruction | Retire cycle range | Body instructions |
|---|---|---|---:|
| 0x80002278 | 0x800022BC | 550920–550931 | 12 |

The sequence of PCs is 0x80002278, 0x8000227C, 0x80002280, 0x80002284, 0x80002288, 0x8000228C, 0x800022A0, 0x800022A4, 0x800022B0, 0x800022B4, 0x800022B8, 0x800022BC. The call is one extra instruction. For 5/10 the quotient is zero and the normalization loop can be skipped, so the 12-instruction body is cheaper than the fixed hardware division delay for these operands. Relative magnitudes and quotient bit length determine the software path.

##### Configuration and commands

- Program: Dhrystone
- Assigned loop count: 1100
- Architectures: RV32I and RV32IM
- Divider latency: 34 cycles

```bash
for a in rv32i rv32im; do
    make -C software dhrystone LOOPS=1100 ARCH="$a" BUILD=../build/t2-q2
    make -C 2-rv32im sim DIV_LATENCY=34 \
        ELF="../build/t2-q2/sw/mycpu/$a/dhrystone.elf" \
        SIM_ARGS="+retire-log=$(pwd)/build/logs/personal/questions/t2-q2-$a-retire.log"
done
```

##### Measurements

| Metric | RV32I | RV32IM |
|---|---:|---:|
| Perf cycles | 537983 | 534683 |
| Perf instret | 537982 | 534682 |
| Cycles/loop | 489 | 486 |
| DMIPS/MHz × 1000 | 1163 | 1170 |
| Total cycles | 570523 | 563720 |
| Total instret | 570523 | 562292 |
| Cycles − instret | 0 | 1428 |
| Self-check | PASS | PASS |

The RV32IM build reduces the measured region by 3300 cycles (about 0.61%)
and the whole program by 6803 cycles (about 1.19%).

##### Retire-log instruction count

| Hardware division/remainder instruction | RV32I | RV32IM |
|---|---:|---:|
| DIV | 0 | 0 |
| DIVU | 0 | 21 |
| REM | 0 | 0 |
| REMU | 0 | 21 |
| Total | 0 | 42 |

The RV32IM retire log contains 1428 idle cycles; both retire logs are
available for an operand-by-operand comparison with the libgcc routines.

##### Evidence

- `build/logs/personal/questions/t2-q2-rv32i.log`
- `build/logs/personal/questions/t2-q2-rv32im.log`
- `build/logs/personal/questions/t2-q2-rv32i-retire.log`
- `build/logs/personal/questions/t2-q2-rv32im-retire.log`

#### Q3 — One Division under the Microscope

Original file: [b31119b — original prediction/plan](https://github.com/roywatermelon11370/ca2026-mycpu/blob/b31119b9a25c30fec91da5be86cf971b04a24ed9/notes/t2-q3.md). Measurement source: `notes/t2-q3-results.md`.

The selected division is the second ordinary division and the trace begins at 8620. The PC, write-enable and first two restoring iterations are analyzed under Exercises 2.3 and 2.6. The screenshots do not directly expose a signal called completes; the observed PC/write-enable show its architectural effect.

##### Configuration and selected instruction

- Program: `qrcode`, RV32IM
- Divider latency: `DIV_LATENCY=34`
- Trace start: `8620`
- Selected instruction: the second division in the T2 Q1 retire log
- PC: `0x80000DA4`
- Instruction: `div s11, s11, a7`
- Dividend: `0x00000022` (34)
- Divisor: `0x00000001` (1)

Command (from the repository root):

```bash
make -C 2-rv32im sim \
    DIV_LATENCY=34 \
    ELF=../build/t2-q1/sw/mycpu/rv32im/qrcode.elf \
    SIM_ARGS="+trace=../build/logs/personal/questions/t2-q3.fst +trace-start=8620"
```

The simulator completed with `cycles=2323774 instret=2059662`.
The corresponding Q1 retire record is:

```text
idle 34
pc=80000da4 inst=031dcdb3 next=80000da8 rd=27 val=00000022 mem=- csr=- trap=- halt=0 mip=-
```

##### Request and response

| Signal | Request | Response |
|---|---:|---:|
| Cycle (zero-based) | 8626 | 8660 |
| GTKWave marker (same clock phase) | 25514 ps | 25582 ps |
| `io_req_valid` | 1 | 1 |
| `io_req_ready` | 1 | 0 |
| `io_resp_valid` | 0 | 1 |
| `io_busy` | 0 | 1 |
| `state` | `00` (Idle) | `11` (Finish) |
| `pc` | `0x80000DA4` | `0x80000DA4` |
| `io_wen` | 0 | 1 |

The request screenshot has a marker at 25513 ps (the request signals are
also high during the following low phase at 25514 ps). The response
screenshot has a marker at 25582 ps. Compare the same clock phase:

$$
\frac{25582-25514}{2}=34\ \text{cycles}
$$

The `ps` labels are simulation timestamps, not a measured physical clock frequency.

**Figure: Request (25513 ps).**

![Request at 25513 ps](https://raw.githubusercontent.com/roywatermelon11370/ca2026-mycpu/main/notes/screenshots/t2-q3/01-request-25513ps.png)

*Request at 25513 ps*

**Figure: Response (25582 ps).**

![Response at 25582 ps](https://raw.githubusercontent.com/roywatermelon11370/ca2026-mycpu/main/notes/screenshots/t2-q3/05-response-25582ps.png)

*Response at 25582 ps*

##### PC and register write enable

![Full divider operation: PC, busy, register write-enable](https://raw.githubusercontent.com/roywatermelon11370/ca2026-mycpu/main/notes/screenshots/t2-q3/06-full-division-overview.png)

*Full divider operation: PC, busy, register write-enable*

| Cycle (inclusive) | PC | `io_wen` |
|---|---|---:|
| 8626–8659 | `0x80000DA4` | 0 |
| 8660 (response) | `0x80000DA4` | 1 |

The instruction advances to `0x80000DA8` after the response and writes
`0x00000022` to `s11` (x27), as recorded in the retire log.

##### Divider register measurements

| Observation | Cycle (zero-based) | GTKWave marker | `count` | `quotient` | `remainder` |
|---|---:|---:|---:|---|---|
| After setup | 8628 | 25518 ps | 0 | `0x00000022` | `0x00000000` |
| After iteration 1 | 8629 | 25520 ps | 1 | `0x00000044` | `0x00000000` |
| After iteration 2 | 8630 | 25522 ps | 2 | `0x00000088` | `0x00000000` |
| After iteration 32 (response) | 8660 | 25582 ps | 0 (wraparound) | `0x00000022` | `0x00000000` |

**Figure: Setup completed (25518 ps).**

![Setup at 25518 ps](https://raw.githubusercontent.com/roywatermelon11370/ca2026-mycpu/main/notes/screenshots/t2-q3/02-setup-25518ps.png)

*Setup at 25518 ps*

**Figure: Iteration 1 completed (25520 ps).**

![Iteration 1 at 25520 ps](https://raw.githubusercontent.com/roywatermelon11370/ca2026-mycpu/main/notes/screenshots/t2-q3/03-iteration-1-25520ps.png)

*Iteration 1 at 25520 ps*

**Figure: Iteration 2 completed (25522 ps).**

![Iteration 2 at 25522 ps](https://raw.githubusercontent.com/roywatermelon11370/ca2026-mycpu/main/notes/screenshots/t2-q3/04-iteration-2-25522ps.png)

*Iteration 2 at 25522 ps*

##### Evidence files

- `build/logs/personal/questions/t2-q1-retire.log`
- `build/logs/personal/questions/t2-q3.log`
- `build/logs/personal/questions/t2-q3.fst`

The hand calculation and completes contract are discussed under Exercises 2.3 and 2.6.

## T3 — CSRs, Traps and Counters

### Implementation and evidence

T3 introduces machine CSRs, precise traps, CLINT, MRET, WFI and hardware performance monitoring.

#### Exercises 3.2 and 3.9 — Trap entry and division restart

[CsrFile.scala, lines 365–369](https://github.com/roywatermelon11370/ca2026-mycpu/blob/004a72096f6e86a21143567f361ca8a428119eef/3-csr-trap/src/main/scala/mycpu/csrtrap/CsrFile.scala#L365-L369)

```scala
  val meiEligible = mip(Mei) && mie(Mei)
  val msiEligible = mip(Msi) && mie(Msi)
  val mtiEligible = mip(Mti) && mie(Mti)

  val anyEligible = meiEligible || msiEligible || mtiEligible
```

The later commit explicitly forms eligibility for the three interrupt sources. The Q1 retire log shows a timer interrupt at cycle 182, cause 0x80000007, PC 0x80000248 (DIVU), with redirect to 0x80000044 and no architectural side effect. Two divider cycles were lost; MRET retires at 250, and the restarted division retires at 285 after 34 idle cycles. Interrupts at 348 and 514 interrupt the same instruction. This demonstrates precise restart behavior.

#### Exercise 3.5 — Counter inhibition and event partition

Source: [CsrFile.scala](https://github.com/roywatermelon11370/ca2026-mycpu/blob/f26de98fa7d830c7059ce6d3ed5aac080b6776b9/3-csr-trap/src/main/scala/mycpu/csrtrap/CsrFile.scala).

Eight normal divisions each contribute 34 busy cycles in T3 Q3, totaling 272. Moving a NOP from after the freeze to before it changes mcycle from 320 to 321 and minstret from 48 to 49. Event 1 stays 272, event 2 stays 9, and the partition identity holds for both versions. The whole-program counts are unchanged, demonstrating that the freeze defines the interval rather than changing the workload.

The archived strict lint check failed on unused bits of the original eligible signal. Commit 004a720 changes the CSR eligibility logic; its complete post-revision lint/unit-suite result has not been retained. Related CPU: [CPU.scala](https://github.com/roywatermelon11370/ca2026-mycpu/blob/f26de98fa7d830c7059ce6d3ed5aac080b6776b9/3-csr-trap/src/main/scala/mycpu/csrtrap/CPU.scala).

### Public verification

Saved batch: `build/logs/20261220-121426/` (Dec 20–21), before the Dec 26 T3/T4 revision.

| Command | Archived status |
|---|---|
| `make -C 3-csr-trap test` | FAIL |
| `make -C 3-csr-trap test-riscv-tests` | PASS |
| `make -C 3-csr-trap test-programs` | PASS |
| `make -C 3-csr-trap check-rv32emu` | PASS |
| `make -C 3-csr-trap check-uart` | PASS |
| `make -C 3-csr-trap cosim-programs` | PASS |
| `make -C 3-csr-trap act4` | FAIL |

Exact `make test` summary:

```text
[info] Tests: succeeded 140, failed 1, canceled 0, ignored 0, pending 0
```

Strict lint failed on unused bits of the previous eligible signal; ACT4 was blocked by local changes in riscv-arch-test. No complete passing post-revision result is retained.

#### Mutation tests (expected failures)

The following saved injected-defect tests are expected to fail. The actual summaries show the recorded test failures.

| Command | Actual unit-test summary |
|---|---|
| `make -C 3-csr-trap test-riscv-tests MUTANT=csr-always-writes` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 3-csr-trap test-riscv-tests MUTANT=mret-no-mpie` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 3-csr-trap test-riscv-tests MUTANT=mtip-bit5` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 3-csr-trap test-riscv-tests MUTANT=mtval-zero` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 3-csr-trap test-riscv-tests MUTANT=no-illegal-csr` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 3-csr-trap test-riscv-tests MUTANT=no-sign-fix` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 3-csr-trap test-riscv-tests MUTANT=sra` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |

<details>
<summary>Command-produced output excerpts</summary>

**`make -C 3-csr-trap test`**

```text
[info]   + rv32ui: 40 of 40 passed 
[info]   + rv32um: 8 of 8 passed 
[info]   + t3mi: 9 of 9 passed 
[info] Total number of tests run: 141
[info] Tests: succeeded 140, failed 1, canceled 0, ignored 0, pending 0
[info] *** 1 TEST FAILED ***
```

**`make -C 3-csr-trap test-riscv-tests`**

```text
[info]   + rv32ui: 40 of 40 passed 
[info]   + rv32um: 8 of 8 passed 
[info]   + t3mi: 9 of 9 passed 
[info] Total number of tests run: 1
[info] Tests: succeeded 1, failed 0, canceled 0, ignored 0, pending 0
[info] All tests passed.
```

**`make -C 3-csr-trap test-programs`**

```text
check-model (expected): PASS (19 programs, T3, rv32im_zicsr)
```

**`make -C 3-csr-trap check-rv32emu`**

```text
check-model (rv32emu): PASS (16 programs, T3, rv32im_zicsr)
```

**`make -C 3-csr-trap check-uart`**

```text
check-model (uart): PASS
```

**`make -C 3-csr-trap cosim-programs`**

```text
[info] PASS quicksort: 25609 records in 26153 cycles (544 without a record) agree with the golden model, exit 0
[info] PASS sb: 10040 records in 14664 cycles (4624 without a record) agree with the golden model, exit 0
[... 12 intervening program-result lines omitted; see original log ...]
[info] PASS fibonacci: 2552643 records in 2552643 cycles (0 without a record) agree with the golden model, exit 0
[info] PASS jit: 795 records in 795 cycles (0 without a record) agree with the golden model, exit 42
```

**`make -C 3-csr-trap act4`**

```text
act4: /mnt/c/Projects/CA_HW3/ca2026-mycpu/externals/riscv-arch-test has local changes:
?? tests/priv/ExceptionsVx/
make[1]: *** [Makefile:212: elfs] Error 1
make: *** [Makefile:121: act4] Error 2
```

</details>

### Benchmark report

Recorded source: `build/bench/t3.csv`. Timed-region cycles/instret differ from whole-run and HPM counters.

| Variant | Architecture | Benchmark | Cycles | Instret | CPI | Exit |
|---|---|---|---:|---:|---:|---:|
| div34 | rv32i_zicsr | dhrystone | 244521 | 244520 | 1.000 | 0 |
| div34 | rv32i_zicsr | duremark | 1909733 | 1909832 | 1.000 | 0 |
| div34 | rv32i_zicsr | qrcode-table-L | 1071313 | 1071305 | 1.000 | 0 |
| div34 | rv32im_zicsr | dhrystone | 243021 | 243020 | 1.000 | 0 |
| div34 | rv32im_zicsr | duremark | 921034 | 921133 | 1.000 | 0 |
| div34 | rv32im_zicsr | qrcode-table-L | 722304 | 630122 | 1.146 | 0 |
| div66 | rv32im_zicsr | dhrystone | 243021 | 243020 | 1.000 | 0 |
| div66 | rv32im_zicsr | duremark | 921034 | 921133 | 1.000 | 0 |
| div66 | rv32im_zicsr | qrcode-table-L | 809056 | 630122 | 1.284 | 0 |

<details>
<summary>Original benchmark CSV (30 rows)</summary>

```csv
task,variant,arch,benchmark,cycles,instret,cpi,score,score_unit,run_cycles,run_instret,run_cpi,exit,hpm_cycles,hpm_instret,hpm1,hpm2,hpm3,hpm4,hpm5,hpm6,hpm7,hpm8
T3,div34,rv32i_zicsr,dhrystone,244521,244520,1.000,1163,DMIPS/MHz*1000,282004,282004,1.000,0,244541,244541,0,43509,0,0,0,0,0,0
T3,div34,rv32i_zicsr,duremark,1909733,1909832,1.000,10472,DureMark/MHz*1000,1946880,1946880,1.000,0,1909846,1909846,0,396716,0,0,0,0,0,0
T3,div34,rv32i_zicsr,qrcode-table-L,1071313,1071305,1.000,-,-,5594280,5594280,1.000,0,1071321,1071321,0,194121,0,0,0,0,0,0
T3,div34,rv32i_zicsr,qrcode-table-M,1061132,1061124,1.000,-,-,5594280,5594280,1.000,0,1061140,1061140,0,189879,0,0,0,0,0,0
T3,div34,rv32i_zicsr,qrcode-table-Q,1455950,1455942,1.000,-,-,5594280,5594280,1.000,0,1455958,1455958,0,266083,0,0,0,0,0,0
T3,div34,rv32i_zicsr,qrcode-table-H,1881637,1881629,1.000,-,-,5594280,5594280,1.000,0,1881645,1881645,0,348306,0,0,0,0,0,0
T3,div34,rv32i_zicsr,qrcode-bitwise-L,1136203,1136195,1.000,-,-,5976211,5976211,1.000,0,1136211,1136211,0,204077,0,0,0,0,0,0
T3,div34,rv32i_zicsr,qrcode-bitwise-M,1170103,1170095,1.000,-,-,5976211,5976211,1.000,0,1170111,1170111,0,206324,0,0,0,0,0,0
T3,div34,rv32i_zicsr,qrcode-bitwise-Q,1576482,1576474,1.000,-,-,5976211,5976211,1.000,0,1576490,1576490,0,284323,0,0,0,0,0,0
T3,div34,rv32i_zicsr,qrcode-bitwise-H,1972510,1972502,1.000,-,-,5976211,5976211,1.000,0,1972518,1972518,0,361340,0,0,0,0,0,0
T3,div34,rv32im_zicsr,dhrystone,243021,243020,1.000,1170,DMIPS/MHz*1000,276147,272951,1.012,0,243041,243041,0,43509,0,0,0,0,0,0
T3,div34,rv32im_zicsr,duremark,921034,921133,1.000,21714,DureMark/MHz*1000,945691,940863,1.005,0,921147,921147,0,142033,0,0,0,0,0,0
T3,div34,rv32im_zicsr,qrcode-table-L,722304,630122,1.146,-,-,3722192,3215286,1.158,0,722312,630138,92174,83410,0,0,0,0,0,0
T3,div34,rv32im_zicsr,qrcode-table-M,730272,637716,1.145,-,-,3722192,3215286,1.158,0,730280,637732,92548,83770,0,0,0,0,0,0
T3,div34,rv32im_zicsr,qrcode-table-Q,959318,825486,1.162,-,-,3722192,3215286,1.158,0,959326,825502,133824,108706,0,0,0,0,0,0
T3,div34,rv32im_zicsr,qrcode-table-H,1200142,1023198,1.173,-,-,3722192,3215286,1.158,0,1200150,1023214,176936,134044,0,0,0,0,0,0
T3,div34,rv32im_zicsr,qrcode-bitwise-L,787185,695003,1.133,-,-,4104258,3597148,1.141,0,787193,695019,92174,93366,0,0,0,0,0,0
T3,div34,rv32im_zicsr,qrcode-bitwise-M,839234,746678,1.124,-,-,4104258,3597148,1.141,0,839242,746694,92548,100215,0,0,0,0,0,0
T3,div34,rv32im_zicsr,qrcode-bitwise-Q,1079845,946013,1.141,-,-,4104258,3597148,1.141,0,1079853,946029,133824,126946,0,0,0,0,0,0
T3,div34,rv32im_zicsr,qrcode-bitwise-H,1291019,1114075,1.159,-,-,4104258,3597148,1.141,0,1291027,1114091,176936,147078,0,0,0,0,0,0
T3,div66,rv32im_zicsr,dhrystone,243021,243020,1.000,1170,DMIPS/MHz*1000,279155,272951,1.023,0,243041,243041,0,43509,0,0,0,0,0,0
T3,div66,rv32im_zicsr,duremark,921034,921133,1.000,21714,DureMark/MHz*1000,950235,940863,1.010,0,921147,921147,0,142033,0,0,0,0,0,0
T3,div66,rv32im_zicsr,qrcode-table-L,809056,630122,1.284,-,-,4199896,3215374,1.306,0,809064,630138,178926,83410,0,0,0,0,0,0
T3,div66,rv32im_zicsr,qrcode-table-M,817376,637716,1.282,-,-,4199896,3215374,1.306,0,817384,637732,179652,83770,0,0,0,0,0,0
T3,div66,rv32im_zicsr,qrcode-table-Q,1085270,825486,1.315,-,-,4199896,3215374,1.306,0,1085278,825502,259776,108706,0,0,0,0,0,0
T3,div66,rv32im_zicsr,qrcode-table-H,1366670,1023198,1.336,-,-,4199896,3215374,1.306,0,1366678,1023214,343464,134044,0,0,0,0,0,0
T3,div66,rv32im_zicsr,qrcode-bitwise-L,873937,695003,1.257,-,-,4581846,3597192,1.274,0,873945,695019,178926,93366,0,0,0,0,0,0
T3,div66,rv32im_zicsr,qrcode-bitwise-M,926338,746678,1.241,-,-,4581846,3597192,1.274,0,926346,746694,179652,100215,0,0,0,0,0,0
T3,div66,rv32im_zicsr,qrcode-bitwise-Q,1205797,946013,1.275,-,-,4581846,3597192,1.274,0,1205805,946029,259776,126946,0,0,0,0,0,0
T3,div66,rv32im_zicsr,qrcode-bitwise-H,1457547,1114075,1.308,-,-,4581846,3597192,1.274,0,1457555,1114091,343464,147078,0,0,0,0,0,0
```

</details>

**Reference comparison.** The archived CSV contains 30 rows. All 15 matching rows in the [task README reference table](https://github.com/roywatermelon11370/ca2026-mycpu/blob/f26de98fa7d830c7059ce6d3ed5aac080b6776b9/3-csr-trap/README.md) agree with the CSV across all 120 directly comparable data cells (zero mismatches). This comparison covers the README-listed rows and fields, not the entire CSV or a new regression after the December 26 revision.

### Personalized questions

#### Q1 — Where Does the Timer Land?

Original file: [b31119b — original prediction/plan](https://github.com/roywatermelon11370/ca2026-mycpu/blob/b31119b9a25c30fec91da5be86cf971b04a24ed9/notes/t3-q1.md). Measurement source: `notes/t3-q1-results.md`.

**Prediction comparison:** at least one abandoned division and 34-cycle normal restarts were predicted. Six interrupted attempts occurred. The first three original trap records are:
```text
cycle 182: pc=80000248 inst=00000000 next=80000044 rd=0 val=00000000 mem=- csr=- trap=80000007:00000000 halt=0 mip=00000080
cycle 348: pc=80000248 inst=00000000 next=80000044 rd=0 val=00000000 mem=- csr=- trap=80000007:00000000 halt=0 mip=00000080
cycle 514: pc=80000248 inst=00000000 next=80000044 rd=0 val=00000000 mem=- csr=- trap=80000007:00000000 halt=0 mip=00000080
```
Cycle labels are reconstructed from retire and idle records.

##### Configuration and command

- Custom program: `irqtrap-div`, RV32IM_Zicsr
- PERIOD: 127 ticks
- TICK_DIVISOR: 1 (default)
- Divider latency: 34 cycles
- Checksum loop count: 3000
- Volatile unsigned divisor: 7

```bash
make -C software irqtrap-div ARCH=rv32im_zicsr
make -C 3-csr-trap sim ELF=../build/sw/mycpu/rv32im_zicsr/irqtrap-div.elf \
    SIM_ARGS="+retire-log=$(pwd)/build/logs/personal/questions/t3-q1-retire.log"
```

##### Simulator output

```text
checksum: 17fff77d
ticks: 6
wfi: 2 more ticks, woken at least twice
mie: 00000000, mip.MTIP: 1, bad causes: 0
perf: 6 of 8 ticks landed in the checksum
cycles=143809 instret=40550
```

The simulator exited with code 0. The checksum matches the previously
recorded prediction in `notes/t3-q1.md`.

##### Interrupt records and cycle positions

Cycle indices below are zero-based, calculated by counting each `pc=`
record as one cycle and adding the number of cycles in each `idle` record.
The recorded timer compare values were decoded from the writes to
`0x02004000` (mtimecmp low half). All relevant high halves were zero.

| Interrupt | mtimecmp value / pending cycle | Trap cycle | Interrupted PC | Prior idle cycles |
|---:|---:|---:|---|---:|
| 1 | 182 | 182 | `0x80000248` | 2 |
| 2 | 348 | 348 | `0x80000248` | 5 |
| 3 | 514 | 514 | `0x80000248` | 5 |
| 4 | 680 | 680 | `0x80000248` | 5 |
| 5 | 846 | 846 | `0x80000248` | 5 |
| 6 | 1012 | 1012 | `0x80000248` | 5 |
| 7 | 140132 | 140134 | `0x800002EC` | 0 |
| 8 | 140297 | 140299 | `0x800002EC` | 0 |

The first six interrupt records have cause `0x80000007`, `mip=00000080`
and PC `0x80000248`, which disassembles to `divu a3,a5,a4`.
For example, the first interrupt is recorded as:

```text
idle 2
pc=80000248 inst=00000000 next=80000044 rd=0 val=00000000 mem=- csr=- trap=80000007:00000000 halt=0 mip=00000080
```

##### Interrupted division and restart measurements

| Interrupt | Trap cycle | Lost division cycles | MRET cycle | Retried division retire cycle | Retry idle cycles |
|---:|---:|---:|---:|---:|---:|
| 1 | 182 | 2 | 250 | 285 | 34 |
| 2 | 348 | 5 | 416 | 451 | 34 |
| 3 | 514 | 5 | 582 | 617 | 34 |
| 4 | 680 | 5 | 748 | 783 | 34 |
| 5 | 846 | 5 | 914 | 949 | 34 |
| 6 | 1012 | 5 | 1071 | 1106 | 34 |

The `mret` records return to `0x80000248`. Each corresponding division
retire record is preceded by `idle 34`. The two WFI retire records have
112 and 92 idle cycles, respectively, before WFI retires.

##### Whole-run cycle accounting

| Event | Count / measured cycles | Non-retirement cycles |
|---|---:|---:|
| Retired DIVU instructions | 3015 | 102510 |
| Retired REMU instructions | 15 | 510 |
| Interrupted division attempts | 6 | 27 |
| WFI waits | 2 | 204 |
| Timer interrupt trap cycles | 8 | 8 |
| Other idle cycles | 0 | 0 |
| Total | – | 103259 |

The log contains 103251 idle cycles and eight trap records. The total
matches the simulator counters exactly:

$$
143809-40550=103259=103251+8.
$$

##### Evidence

- `build/logs/personal/questions/t3-q1.log`
- `build/logs/personal/questions/t3-q1-retire.log`
- `build/sw/mycpu/rv32im_zicsr/irqtrap-div.dis`

#### Q2 — The Tick Divisor

Original file: [b31119b — original prediction/plan](https://github.com/roywatermelon11370/ca2026-mycpu/blob/b31119b9a25c30fec91da5be86cf971b04a24ed9/notes/t3-q2.md). Measurement source: `notes/t3-q2-results.md`.

**Prediction comparison:** irqtrap was predicted to take approximately 461528 cycles; actual 460045 (1483 fewer). Total increase 424517=313520 additional retired instructions+110997 additional non-retirement cycles. The same six timer ticks and two WFI wakes occur, but zero ticks land in checksum at divisor 38. Aggregate counters alone do not isolate each WFI wait. The perf counters remain consistent and 16-program co-simulation passes at the assigned tick divisor.

##### Configuration and commands

- Programs: `irqtrap` and `perf`, RV32IM_Zicsr
- Default `TICK_DIVISOR`: 1
- Assigned `TICK_DIVISOR`: 38

```bash
make -C software irqtrap perf ARCH=rv32im_zicsr
make -C 3-csr-trap sim ELF=../build/sw/mycpu/rv32im_zicsr/irqtrap.elf
make -C 3-csr-trap sim TICK_DIVISOR=38 ELF=../build/sw/mycpu/rv32im_zicsr/irqtrap.elf
make -C 3-csr-trap sim TICK_DIVISOR=38 ELF=../build/sw/mycpu/rv32im_zicsr/perf.elf
make -C 3-csr-trap cosim-programs TICK_DIVISOR=38
```

##### irqtrap measurements

| Metric | Default (1) | Assigned (38) |
|---|---:|---:|
| Cycles | 35528 | 460045 |
| Instret | 31550 | 345070 |
| Cycles − instret | 3978 | 114975 |
| Checksum | `88080046` | `88080046` |
| Ticks | 6 | 6 |
| Additional WFI ticks | 2 | 2 |
| Ticks landed in checksum | 6 of 8 | 0 of 8 |
| `mie` | `00000000` | `00000000` |
| `mip.MTIP` | 1 | 1 |
| Bad causes | 0 | 0 |

The assigned run takes 424517 more cycles than the default run.

##### perf measurements (TICK_DIVISOR=38)

| Metric | Value |
|---|---:|
| Work checksum | `50cc2483` |
| mcycle | 3552 |
| minstret | 1410 |
| hpm1: divider busy | 2142 |
| hpm2: taken branch or jump | 128 |
| hpm3: trap taken | 0 |
| hpm4: load-use stall | 0 |
| hpm5: flush bubble | 0 |
| hpm6: I-side wait | 0 |
| hpm7: D-side wait | 0 |
| hpm8: other | 0 |
| Total cycles | 17028 |
| Total instret | 12846 |

The perf output confirms the counter partition check:
`3552 - 1410 = 2142`.

##### Co-simulation

All 16 programs agree with the golden model: `quicksort`, `sb`, `strings`,
`muldiv`, `qrcode`, `dhrystone`, `duremark`, `ecall`, `perf`, `irqtrap`,
`quiz-arith`, `quiz-sine`, `quiz-nn`, `quiz-enc`, `fibonacci`, and `jit`.
The `jit` program's matching exit code is 42; the other 15 exit with 0.

##### Evidence

- `build/logs/personal/questions/t3-q2-default.log`
- `build/logs/personal/questions/t3-q2-irqtrap.log`
- `build/logs/personal/questions/t3-q2-perf.log`
- `build/logs/personal/questions/t3-q2-cosim.log`

#### Q3 — Counters around My Own Code

Original file: [b31119b — original prediction/plan](https://github.com/roywatermelon11370/ca2026-mycpu/blob/b31119b9a25c30fec91da5be86cf971b04a24ed9/notes/t3-q3.md). Measurement source: `notes/t3-q3-results.md`.

**Prediction comparison:** both versions match the predicted 272 divider busy cycles and 9 taken control transfers. Moving NOP inside the measurement window increases mcycle and minstret by one each, leaving the partition sum unchanged.

##### Configuration and commands

- Version A: `perf-div-loop` (freeze, then NOP)
- Version B: `perf-div-loop-adjusted` (NOP, then freeze)
- Architecture: RV32IM_Zicsr
- Divider latency: 34 cycles; default tick divisor: 1
- Loop iterations: 8; unsigned divisor: 7

```bash
make -C software perf-div-loop perf-div-loop-adjusted ARCH=rv32im_zicsr
make -C 3-csr-trap sim ELF=../build/sw/mycpu/rv32im_zicsr/perf-div-loop.elf \
    SIM_ARGS="+retire-log=$(pwd)/build/logs/personal/questions/t3-q3-retire.log"
make -C 3-csr-trap sim ELF=../build/sw/mycpu/rv32im_zicsr/perf-div-loop-adjusted.elf \
    SIM_ARGS="+retire-log=$(pwd)/build/logs/personal/questions/t3-q3-adjusted-retire.log"
```

##### Measurements

| Counter or result | Version A | Version B | Difference (B − A) |
|---|---:|---:|---:|
| Work result | `0000006c` | `0000006c` | 0 |
| mcycle | 320 | 321 | +1 |
| minstret | 48 | 49 | +1 |
| Event 1: divider busy | 272 | 272 | 0 |
| Event 2: taken branch or jump | 9 | 9 | 0 |
| Event 3: trap taken | 0 | 0 | 0 |
| Event 4: load-use stall | 0 | 0 | 0 |
| Event 5: flush bubble | 0 | 0 | 0 |
| Event 6: I-side wait | 0 | 0 | 0 |
| Event 7: D-side wait | 0 | 0 | 0 |
| Event 8: other | 0 | 0 | 0 |
| mcycle − minstret | 272 | 272 | 0 |
| Partition event sum | 272 | 272 | 0 |
| Whole-program cycles | 12546 | 12546 | 0 |
| Whole-program instret | 11050 | 11050 | 0 |
| Exit status | 0 | 0 | – |

Both runs print `partition: mcycle - minstret equals the sum of events 1, 4, 5, 6, 7, 8`,
`traps in the loop: 0`, and `taken branches counted: yes`.

##### Disassembly evidence

The compiled `work` function is identical in both versions:

```asm
80000044: li    a5,21
80000048: li    a0,0
8000004c: lui   a2,0x80002
80000050: li    a3,189
80000054: lw    a4,48(a2)
80000058: divu  a4,a5,a4
8000005c: addi  a5,a5,21
80000060: add   a0,a0,a4
80000064: bne   a5,a3,80000054
80000068: ret
```

| Control transfer | Address | Taken count in work region |
|---|---|---:|
| Call to work | `0x8000011C` | 1 |
| Backward BNE | `0x80000064` | 7 |
| RET | `0x80000068` | 1 |
| Total | – | 9 |

Version A:

```asm
80000118: csrw  mcountinhibit,a5
8000011c: jal   80000044 <work>
80000120: mv    a1,a0
80000124: csrw  mcountinhibit,s0
80000128: nop
8000012c: csrr  a5,mcycle
```

Version B:

```asm
80000118: csrw  mcountinhibit,a5
8000011c: jal   80000044 <work>
80000120: mv    a1,a0
80000124: nop
80000128: csrw  mcountinhibit,s0
8000012c: csrr  a5,mcycle
```

The measured Event 2 result matches the earlier prediction of 9. The
two binaries execute the same total number of instructions; only whether
the NOP falls inside the counter measurement window changes.

##### Evidence

- `build/logs/personal/questions/t3-q3.log`
- `build/logs/personal/questions/t3-q3-adjusted.log`
- `build/logs/personal/questions/t3-q3-retire.log`
- `build/logs/personal/questions/t3-q3-adjusted-retire.log`
- `build/sw/mycpu/rv32im_zicsr/perf-div-loop.dis`
- `build/sw/mycpu/rv32im_zicsr/perf-div-loop-adjusted.dis`

## T4 — Five-Stage Pipeline

### Implementation and evidence

The five-stage pipeline has Stall, Forward and EarlyBranch variants. It preserves in-order retirement while overlapping instructions.

#### Exercise 4.2 — Load-use stalls and forwarding

Sources: [Hazard.scala](https://github.com/roywatermelon11370/ca2026-mycpu/blob/f26de98fa7d830c7059ce6d3ed5aac080b6776b9/4-pipeline/src/main/scala/mycpu/pipeline/Hazard.scala) and [CPU.scala](https://github.com/roywatermelon11370/ca2026-mycpu/blob/004a72096f6e86a21143567f361ca8a428119eef/4-pipeline/src/main/scala/mycpu/pipeline/CPU.scala).

The Q2 dependent loads occur at PC 0x80000068 and 0x8000006C. The consumer in ID waits while the producer progresses through EX/MEM. Its stall interval is 3813–3817 ps on Stall (two cycles), 3785–3787 ps on Forward (one), and 3777–3779 ps on EarlyBranch (one). The consumer reads 42 on all variants. The Q2 screenshots and retire-log excerpts directly demonstrate the dependency and stall.

#### Exercise 4.4 — CSR serialization

The Q3 first iteration shows two idle cycles before csrr and two after it:

```text
pc=80000068 inst=fff28293 next=8000006c rd=5 val=00000009
pc=8000006c inst=00000013 next=80000070 rd=0 val=00000000
idle 2
pc=80000070 inst=b0302373 next=80000074 rd=6 val=00000000
idle 2
pc=80000074 inst=00030393 next=80000078 rd=7 val=00000000
```

Older instructions must complete before the CSR issues, and younger instructions wait until it commits. Operand forwarding cannot remove this architectural ordering restriction. The four extra cycles per CSR are inferred serialization/other cycles rather than load-use stall counter samples.

The later T4 source update keeps the memory stage enabled while gating new request VALID and READY with req_sent. This targets the earlier memory-wait failures while keeping the response path active. The complete revised suite is not yet verified.

[CPU.scala, lines 340–344](https://github.com/roywatermelon11370/ca2026-mycpu/blob/004a72096f6e86a21143567f361ca8a428119eef/4-pipeline/src/main/scala/mycpu/pipeline/CPU.scala#L340-L344)

```scala
  io.dmem.req.valid := memory.io.dmem.req.valid && !req_sent
  io.dmem.req.bits  := memory.io.dmem.req.bits

  memory.io.dmem.req.ready := io.dmem.req.ready && !req_sent
  memory.io.dmem.resp      := io.dmem.resp
```

### Public verification

Saved batch: `build/logs/20261220-121426/` (Dec 20–21), before the Dec 26 T3/T4 revision.

| Command | Archived status |
|---|---|
| `make -C 4-pipeline test` | FAIL |
| `make -C 4-pipeline test-riscv-tests VARIANT=Stall` | PASS |
| `make -C 4-pipeline test-programs VARIANT=Stall` | PASS |
| `make -C 4-pipeline check-rv32emu VARIANT=Stall` | PASS |
| `make -C 4-pipeline check-uart VARIANT=Stall` | PASS |
| `make -C 4-pipeline cosim-programs VARIANT=Stall` | PASS |
| `make -C 4-pipeline act4 VARIANT=Stall` | FAIL |
| `make -C 4-pipeline test-riscv-tests VARIANT=Forward` | PASS |
| `make -C 4-pipeline test-programs VARIANT=Forward` | PASS |
| `make -C 4-pipeline check-rv32emu VARIANT=Forward` | PASS |
| `make -C 4-pipeline check-uart VARIANT=Forward` | PASS |
| `make -C 4-pipeline cosim-programs VARIANT=Forward` | PASS |
| `make -C 4-pipeline act4 VARIANT=Forward` | FAIL |
| `make -C 4-pipeline test-riscv-tests VARIANT=EarlyBranch` | PASS |
| `make -C 4-pipeline test-programs VARIANT=EarlyBranch` | PASS |
| `make -C 4-pipeline check-rv32emu VARIANT=EarlyBranch` | PASS |
| `make -C 4-pipeline check-uart VARIANT=EarlyBranch` | PASS |
| `make -C 4-pipeline cosim-programs VARIANT=EarlyBranch` | PASS |
| `make -C 4-pipeline act4 VARIANT=EarlyBranch` | FAIL |

Exact `make test` summary:

```text
[info] Tests: succeeded 37, failed 7, canceled 0, ignored 0, pending 0
```

Seven tests failed in PipeProbesSpec, CounterSpec and LatencySpec. The separate ISA/program/rv32emu/UART/co-sim checks passed on each variant; all ACT4 runs were blocked by the external checkout state. No complete passing post-revision result is retained.

#### Mutation tests (expected failures)

The following saved injected-defect tests are expected to fail. The actual summaries show the recorded test failures.

| Command | Actual unit-test summary |
|---|---|
| `make -C 4-pipeline test-riscv-tests VARIANT=EarlyBranch MUTANT=mtip-bit5` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 4-pipeline test-riscv-tests VARIANT=EarlyBranch MUTANT=no-forward-mem` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 4-pipeline test-riscv-tests VARIANT=EarlyBranch MUTANT=sra` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 4-pipeline test-riscv-tests VARIANT=Forward MUTANT=mtip-bit5` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 4-pipeline test-riscv-tests VARIANT=Forward MUTANT=no-flush` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 4-pipeline test-riscv-tests VARIANT=Forward MUTANT=no-forward-mem` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 4-pipeline test-riscv-tests VARIANT=Forward MUTANT=sra` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 4-pipeline test-riscv-tests VARIANT=Stall MUTANT=mtip-bit5` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 4-pipeline test-riscv-tests VARIANT=Stall MUTANT=no-flush` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 4-pipeline test-riscv-tests VARIANT=Stall MUTANT=sra` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |

<details>
<summary>Command-produced output excerpts</summary>

**`make -C 4-pipeline test`**

```text
[info]   + rv32ui: 40 of 40 passed 
[info]   + rv32um: 8 of 8 passed 
[info]   + t3mi: 9 of 9 passed 
[info]   + rv32ui: 40 of 40 passed 
[info]   + rv32um: 8 of 8 passed 
[info]   + t3mi: 9 of 9 passed 
[info]   + rv32ui: 40 of 40 passed 
[info]   + rv32um: 8 of 8 passed 
[info]   + t3mi: 9 of 9 passed 
[info] Total number of tests run: 44
[info] Tests: succeeded 37, failed 7, canceled 0, ignored 0, pending 0
[info] *** 7 TESTS FAILED ***
```

**`make -C 4-pipeline test-riscv-tests VARIANT=Stall`**

```text
[info]   + rv32ui: 40 of 40 passed 
[info]   + rv32um: 8 of 8 passed 
[info]   + t3mi: 9 of 9 passed 
[info]   + rv32ui: 40 of 40 passed 
[info]   + rv32um: 8 of 8 passed 
[info]   + t3mi: 9 of 9 passed 
[info]   + rv32ui: 40 of 40 passed 
[info]   + rv32um: 8 of 8 passed 
[info]   + t3mi: 9 of 9 passed 
[info] Total number of tests run: 3
[info] Tests: succeeded 3, failed 0, canceled 0, ignored 0, pending 0
[info] All tests passed.
```

**`make -C 4-pipeline test-programs VARIANT=Stall`**

```text
check-model (expected): PASS (20 programs, T4, rv32im_zicsr)
```

**`make -C 4-pipeline check-rv32emu VARIANT=Stall`**

```text
check-model (rv32emu): PASS (17 programs, T4, rv32im_zicsr)
```

**`make -C 4-pipeline check-uart VARIANT=Stall`**

```text
check-model (uart): PASS
```

**`make -C 4-pipeline cosim-programs VARIANT=Stall`**

```text
[info] PASS fibonacci: 2552643 records in 3313496 cycles (760853 without a record) agree with the golden model, exit 0
[info] PASS quicksort: 25609 records in 44838 cycles (19229 without a record) agree with the golden model, exit 0
[... 12 intervening program-result lines omitted; see original log ...]
[info] PASS quiz-nn: 4016946 records in 7412565 cycles (3395619 without a record) agree with the golden model, exit 0
[info] PASS quiz-enc: 4426473 records in 7955550 cycles (3529077 without a record) agree with the golden model, exit 0
```

**`make -C 4-pipeline act4 VARIANT=Stall`**

```text
act4: /mnt/c/Projects/CA_HW3/ca2026-mycpu/externals/riscv-arch-test has local changes:
?? tests/priv/ExceptionsVx/
make[1]: *** [Makefile:171: check-pin] Error 1
make: *** [Makefile:134: act4] Error 2
```

**`make -C 4-pipeline test-riscv-tests VARIANT=Forward`**

```text
[info]   + rv32ui: 40 of 40 passed 
[info]   + rv32um: 8 of 8 passed 
[info]   + t3mi: 9 of 9 passed 
[info]   + rv32ui: 40 of 40 passed 
[info]   + rv32um: 8 of 8 passed 
[info]   + t3mi: 9 of 9 passed 
[info]   + rv32ui: 40 of 40 passed 
[info]   + rv32um: 8 of 8 passed 
[info]   + t3mi: 9 of 9 passed 
[info] Total number of tests run: 3
[info] Tests: succeeded 3, failed 0, canceled 0, ignored 0, pending 0
[info] All tests passed.
```

**`make -C 4-pipeline test-programs VARIANT=Forward`**

```text
check-model (expected): PASS (20 programs, T4, rv32im_zicsr)
```

**`make -C 4-pipeline check-rv32emu VARIANT=Forward`**

```text
check-model (rv32emu): PASS (17 programs, T4, rv32im_zicsr)
```

**`make -C 4-pipeline check-uart VARIANT=Forward`**

```text
check-model (uart): PASS
```

**`make -C 4-pipeline cosim-programs VARIANT=Forward`**

```text
[info] PASS fibonacci: 2552643 records in 2872588 cycles (319945 without a record) agree with the golden model, exit 0
[info] PASS quicksort: 25609 records in 33717 cycles (8108 without a record) agree with the golden model, exit 0
[... 12 intervening program-result lines omitted; see original log ...]
[info] PASS quiz-nn: 4016924 records in 5426926 cycles (1410002 without a record) agree with the golden model, exit 0
[info] PASS quiz-enc: 4426473 records in 5633069 cycles (1206596 without a record) agree with the golden model, exit 0
```

**`make -C 4-pipeline act4 VARIANT=Forward`**

```text
act4: /mnt/c/Projects/CA_HW3/ca2026-mycpu/externals/riscv-arch-test has local changes:
?? tests/priv/ExceptionsVx/
make[1]: *** [Makefile:171: check-pin] Error 1
make: *** [Makefile:134: act4] Error 2
```

**`make -C 4-pipeline test-riscv-tests VARIANT=EarlyBranch`**

```text
[info]   + rv32ui: 40 of 40 passed 
[info]   + rv32um: 8 of 8 passed 
[info]   + t3mi: 9 of 9 passed 
[info]   + rv32ui: 40 of 40 passed 
[info]   + rv32um: 8 of 8 passed 
[info]   + t3mi: 9 of 9 passed 
[info]   + rv32ui: 40 of 40 passed 
[info]   + rv32um: 8 of 8 passed 
[info]   + t3mi: 9 of 9 passed 
[info] Total number of tests run: 3
[info] Tests: succeeded 3, failed 0, canceled 0, ignored 0, pending 0
[info] All tests passed.
```

**`make -C 4-pipeline test-programs VARIANT=EarlyBranch`**

```text
check-model (expected): PASS (20 programs, T4, rv32im_zicsr)
```

**`make -C 4-pipeline check-rv32emu VARIANT=EarlyBranch`**

```text
check-model (rv32emu): PASS (17 programs, T4, rv32im_zicsr)
```

**`make -C 4-pipeline check-uart VARIANT=EarlyBranch`**

```text
check-model (uart): PASS
```

**`make -C 4-pipeline cosim-programs VARIANT=EarlyBranch`**

```text
[info] PASS fibonacci: 2552643 records in 2741384 cycles (188741 without a record) agree with the golden model, exit 0
[info] PASS quicksort: 25609 records in 31368 cycles (5759 without a record) agree with the golden model, exit 0
[... 12 intervening program-result lines omitted; see original log ...]
[info] PASS quiz-nn: 4016924 records in 5088987 cycles (1072063 without a record) agree with the golden model, exit 0
[info] PASS quiz-enc: 4426473 records in 5413162 cycles (986689 without a record) agree with the golden model, exit 0
```

**`make -C 4-pipeline act4 VARIANT=EarlyBranch`**

```text
act4: /mnt/c/Projects/CA_HW3/ca2026-mycpu/externals/riscv-arch-test has local changes:
?? tests/priv/ExceptionsVx/
make[1]: *** [Makefile:171: check-pin] Error 1
make: *** [Makefile:134: act4] Error 2
```

</details>

### Quiz pipeline performance

The saved quiz-score gives the minimum of six reference pipeline models as 80.8/100. This differs from the T1 score; pipeline costs are affected by dependency stalls and taken-branch penalties.

```text
t4-stall           90.1   base 8, best 10, correct 3
t4-forward         80.8   base 10, best 4, correct 7
t4-earlybranch     83.4   base 8, best 6, correct 7
t5-stall           90.1   base 8, best 10, correct 3
t5-forward         80.8   base 8, best 5, correct 8
t5-earlybranch     84.4   base 7, best 7, correct 7
quiz on the reference pipelines: 80.8 / 100 (the lowest of 6 models)
```

### Benchmark report

Recorded source: `build/bench/t4.csv`. Timed-region cycles/instret differ from whole-run and HPM counters.

| Variant | Architecture | Benchmark | Cycles | Instret | CPI | Exit |
|---|---|---|---:|---:|---:|---:|
| Stall | rv32i_zicsr | dhrystone | 454039 | 244520 | 1.857 | 0 |
| Stall | rv32i_zicsr | duremark | 3558041 | 1909832 | 1.863 | 0 |
| Stall | rv32i_zicsr | qrcode-table-L | 1902071 | 1071305 | 1.775 | 0 |
| Stall | rv32im_zicsr | dhrystone | 449539 | 243020 | 1.850 | 0 |
| Stall | rv32im_zicsr | duremark | 1610536 | 921133 | 1.748 | 0 |
| Stall | rv32im_zicsr | qrcode-table-L | 1279552 | 630122 | 2.031 | 0 |
| Forward | rv32i_zicsr | dhrystone | 343039 | 244520 | 1.403 | 0 |
| Forward | rv32i_zicsr | duremark | 2762524 | 1909832 | 1.446 | 0 |
| Forward | rv32i_zicsr | qrcode-table-L | 1499416 | 1071305 | 1.400 | 0 |
| Forward | rv32im_zicsr | dhrystone | 341539 | 243020 | 1.405 | 0 |
| Forward | rv32im_zicsr | duremark | 1264259 | 921133 | 1.373 | 0 |
| Forward | rv32im_zicsr | qrcode-table-L | 932478 | 630122 | 1.480 | 0 |
| EarlyBranch | rv32i_zicsr | dhrystone | 323038 | 244520 | 1.321 | 0 |
| EarlyBranch | rv32i_zicsr | duremark | 2634056 | 1909832 | 1.379 | 0 |
| EarlyBranch | rv32i_zicsr | qrcode-table-L | 1366225 | 1071305 | 1.275 | 0 |
| EarlyBranch | rv32im_zicsr | dhrystone | 321538 | 243020 | 1.323 | 0 |
| EarlyBranch | rv32im_zicsr | duremark | 1226074 | 921133 | 1.331 | 0 |
| EarlyBranch | rv32im_zicsr | qrcode-table-L | 912172 | 630122 | 1.448 | 0 |

<details>
<summary>Original benchmark CSV (60 rows)</summary>

```csv
task,variant,arch,benchmark,cycles,instret,cpi,score,score_unit,run_cycles,run_instret,run_cpi,exit,hpm_cycles,hpm_instret,hpm1,hpm2,hpm3,hpm4,hpm5,hpm6,hpm7,hpm8
T4,Stall,rv32i_zicsr,dhrystone,454039,244520,1.857,626,DMIPS/MHz*1000,522693,284053,1.840,0,454087,244541,0,43509,0,122500,87018,0,0,28
T4,Stall,rv32i_zicsr,duremark,3558041,1909832,1.863,5621,DureMark/MHz*1000,3631057,1949554,1.863,0,3558273,1909846,0,396716,0,854943,793432,0,0,52
T4,Stall,rv32i_zicsr,qrcode-table-L,1902071,1071305,1.775,-,-,9942339,5604636,1.774,0,1902093,1071321,0,194121,0,442496,388242,0,0,34
T4,Stall,rv32i_zicsr,qrcode-table-M,1882481,1061124,1.774,-,-,9942339,5604636,1.774,0,1882503,1061140,0,189879,0,441571,379758,0,0,34
T4,Stall,rv32i_zicsr,qrcode-table-Q,2575232,1455942,1.769,-,-,9942339,5604636,1.774,0,2575254,1455958,0,266083,0,587096,532166,0,0,34
T4,Stall,rv32i_zicsr,qrcode-table-H,3320230,1881629,1.765,-,-,9942339,5604636,1.774,0,3320252,1881645,0,348306,0,741961,696612,0,0,34
T4,Stall,rv32i_zicsr,qrcode-bitwise-L,2024506,1136195,1.782,-,-,10652639,5986567,1.779,0,2024528,1136211,0,204077,0,480129,408154,0,0,34
T4,Stall,rv32i_zicsr,qrcode-bitwise-M,2084065,1170095,1.781,-,-,10652639,5986567,1.779,0,2084087,1170111,0,206324,0,501294,412648,0,0,34
T4,Stall,rv32i_zicsr,qrcode-bitwise-Q,2798978,1576474,1.775,-,-,10652639,5986567,1.779,0,2799000,1576490,0,284323,0,653830,568646,0,0,34
T4,Stall,rv32i_zicsr,qrcode-bitwise-H,3487523,1972502,1.768,-,-,10652639,5986567,1.779,0,3487545,1972518,0,361340,0,792313,722680,0,0,34
T4,Stall,rv32im_zicsr,dhrystone,449539,243020,1.850,633,DMIPS/MHz*1000,506351,273149,1.854,0,449587,243041,0,43509,0,119500,87018,0,0,28
T4,Stall,rv32im_zicsr,duremark,1610536,921133,1.748,12418,DureMark/MHz*1000,1655661,941149,1.759,0,1610768,921147,0,142033,0,405503,284066,0,0,52
T4,Stall,rv32im_zicsr,qrcode-table-L,1279552,630122,2.031,-,-,6591269,3216386,2.049,0,1279574,630138,92174,83410,0,390408,166820,0,0,34
T4,Stall,rv32im_zicsr,qrcode-table-M,1292152,637716,2.026,-,-,6591269,3216386,2.049,0,1292174,637732,92548,83770,0,394320,167540,0,0,34
T4,Stall,rv32im_zicsr,qrcode-table-Q,1690946,825486,2.048,-,-,6591269,3216386,2.049,0,1690968,825502,133824,108706,0,514196,217412,0,0,34
T4,Stall,rv32im_zicsr,qrcode-table-H,2110318,1023198,2.062,-,-,6591269,3216386,2.049,0,2110340,1023214,176936,134044,0,642068,268088,0,0,34
T4,Stall,rv32im_zicsr,qrcode-bitwise-L,1402009,695003,2.017,-,-,7301448,3598204,2.029,0,1402031,695019,92174,93366,0,428072,186732,0,0,34
T4,Stall,rv32im_zicsr,qrcode-bitwise-M,1493758,746678,2.001,-,-,7301448,3598204,2.029,0,1493780,746694,92548,100215,0,454074,200430,0,0,34
T4,Stall,rv32im_zicsr,qrcode-bitwise-Q,1914722,946013,2.024,-,-,7301448,3598204,2.029,0,1914744,946029,133824,126946,0,580965,253892,0,0,34
T4,Stall,rv32im_zicsr,qrcode-bitwise-H,2277658,1114075,2.044,-,-,7301448,3598204,2.029,0,2277680,1114091,176936,147078,0,692463,294156,0,0,34
T4,Forward,rv32i_zicsr,dhrystone,343039,244520,1.403,829,DMIPS/MHz*1000,400804,283690,1.413,0,343087,244541,0,43509,0,11500,87018,0,0,28
T4,Forward,rv32i_zicsr,duremark,2762524,1909832,1.446,7239,DureMark/MHz*1000,2819856,1949017,1.447,0,2762713,1909846,0,396716,0,59383,793432,0,0,52
T4,Forward,rv32i_zicsr,qrcode-table-L,1499416,1071305,1.400,-,-,7860718,5602776,1.403,0,1499438,1071321,0,194121,0,39841,388242,0,0,34
T4,Forward,rv32i_zicsr,qrcode-table-M,1480995,1061124,1.396,-,-,7860718,5602776,1.403,0,1481017,1061140,0,189879,0,40085,379758,0,0,34
T4,Forward,rv32i_zicsr,qrcode-table-Q,2039842,1455942,1.401,-,-,7860718,5602776,1.403,0,2039864,1455958,0,266083,0,51706,532166,0,0,34
T4,Forward,rv32i_zicsr,qrcode-table-H,2641212,1881629,1.404,-,-,7860718,5602776,1.403,0,2641234,1881645,0,348306,0,62943,696612,0,0,34
T4,Forward,rv32i_zicsr,qrcode-bitwise-L,1583258,1136195,1.393,-,-,8351648,5984763,1.395,0,1583280,1136211,0,204077,0,38881,408154,0,0,34
T4,Forward,rv32i_zicsr,qrcode-bitwise-M,1621335,1170095,1.386,-,-,8351648,5984763,1.395,0,1621357,1170111,0,206324,0,38564,412648,0,0,34
T4,Forward,rv32i_zicsr,qrcode-bitwise-Q,2195229,1576474,1.392,-,-,8351648,5984763,1.395,0,2195251,1576490,0,284323,0,50081,568646,0,0,34
T4,Forward,rv32i_zicsr,qrcode-bitwise-H,2756866,1972502,1.398,-,-,8351648,5984763,1.395,0,2756888,1972518,0,361340,0,61656,722680,0,0,34
T4,Forward,rv32im_zicsr,dhrystone,341539,243020,1.405,833,DMIPS/MHz*1000,389505,273127,1.426,0,341587,243041,0,43509,0,11500,87018,0,0,28
T4,Forward,rv32im_zicsr,duremark,1264259,921133,1.373,15819,DureMark/MHz*1000,1298923,941127,1.380,0,1264448,921147,0,142033,0,59183,284066,0,0,52
T4,Forward,rv32im_zicsr,qrcode-table-L,932478,630122,1.480,-,-,4807481,3216210,1.495,0,932500,630138,92174,83410,0,43334,166820,0,0,34
T4,Forward,rv32im_zicsr,qrcode-table-M,941057,637716,1.476,-,-,4807481,3216210,1.495,0,941079,637732,92548,83770,0,43225,167540,0,0,34
T4,Forward,rv32im_zicsr,qrcode-table-Q,1232968,825486,1.494,-,-,4807481,3216210,1.495,0,1232990,825502,133824,108706,0,56218,217412,0,0,34
T4,Forward,rv32im_zicsr,qrcode-table-H,1537199,1023198,1.502,-,-,4807481,3216210,1.495,0,1537221,1023214,176936,134044,0,68949,268088,0,0,34
T4,Forward,rv32im_zicsr,qrcode-bitwise-L,1016310,695003,1.462,-,-,5298579,3598116,1.473,0,1016332,695019,92174,93366,0,42373,186732,0,0,34
T4,Forward,rv32im_zicsr,qrcode-bitwise-M,1081387,746678,1.448,-,-,5298579,3598116,1.473,0,1081409,746694,92548,100215,0,41703,200430,0,0,34
T4,Forward,rv32im_zicsr,qrcode-bitwise-Q,1388349,946013,1.468,-,-,5298579,3598116,1.473,0,1388371,946029,133824,126946,0,54592,253892,0,0,34
T4,Forward,rv32im_zicsr,qrcode-bitwise-H,1652856,1114075,1.484,-,-,5298579,3598116,1.473,0,1652878,1114091,176936,147078,0,67661,294156,0,0,34
T4,EarlyBranch,rv32i_zicsr,dhrystone,323038,244520,1.321,880,DMIPS/MHz*1000,373836,283666,1.318,0,323082,244541,0,43509,0,35000,43509,0,0,32
T4,EarlyBranch,rv32i_zicsr,duremark,2634056,1909832,1.379,7592,DureMark/MHz*1000,2685372,1949223,1.378,0,2634231,1909846,0,396716,0,327609,396716,0,0,60
T4,EarlyBranch,rv32i_zicsr,qrcode-table-L,1366225,1071305,1.275,-,-,7140019,5603064,1.274,0,1366246,1071321,0,194121,0,100769,194121,0,0,35
T4,EarlyBranch,rv32i_zicsr,qrcode-table-M,1351740,1061124,1.274,-,-,7140019,5603064,1.274,0,1351761,1061140,0,189879,0,100707,189879,0,0,35
T4,EarlyBranch,rv32i_zicsr,qrcode-table-Q,1853604,1455942,1.273,-,-,7140019,5603064,1.274,0,1853625,1455958,0,266083,0,131549,266083,0,0,35
T4,EarlyBranch,rv32i_zicsr,qrcode-table-H,2393417,1881629,1.272,-,-,7140019,5603064,1.274,0,2393438,1881645,0,348306,0,163452,348306,0,0,35
T4,EarlyBranch,rv32i_zicsr,qrcode-bitwise-L,1440111,1136195,1.267,-,-,7573447,5984731,1.265,0,1440132,1136211,0,204077,0,99809,204077,0,0,35
T4,EarlyBranch,rv32i_zicsr,qrcode-bitwise-M,1475635,1170095,1.261,-,-,7573447,5984731,1.265,0,1475656,1170111,0,206324,0,99186,206324,0,0,35
T4,EarlyBranch,rv32i_zicsr,qrcode-bitwise-Q,1990751,1576474,1.263,-,-,7573447,5984731,1.265,0,1990772,1576490,0,284323,0,129924,284323,0,0,35
T4,EarlyBranch,rv32i_zicsr,qrcode-bitwise-H,2496037,1972502,1.265,-,-,7573447,5984731,1.265,0,2496058,1972518,0,361340,0,162165,361340,0,0,35
T4,EarlyBranch,rv32im_zicsr,dhrystone,321538,243020,1.323,885,DMIPS/MHz*1000,364665,273127,1.335,0,321582,243041,0,43509,0,35000,43509,0,0,32
T4,EarlyBranch,rv32im_zicsr,duremark,1226074,921133,1.331,16312,DureMark/MHz*1000,1258425,941149,1.337,0,1226249,921147,0,142033,0,163009,142033,0,0,60
T4,EarlyBranch,rv32im_zicsr,qrcode-table-L,912172,630122,1.448,-,-,4696591,3216254,1.460,0,912193,630138,92174,83410,0,106436,83410,0,0,35
T4,EarlyBranch,rv32im_zicsr,qrcode-table-M,920466,637716,1.443,-,-,4696591,3216254,1.460,0,920487,637732,92548,83770,0,106402,83770,0,0,35
T4,EarlyBranch,rv32im_zicsr,qrcode-table-Q,1207806,825486,1.463,-,-,4696591,3216254,1.460,0,1207827,825502,133824,108706,0,139760,108706,0,0,35
T4,EarlyBranch,rv32im_zicsr,qrcode-table-H,1508608,1023198,1.474,-,-,4696591,3216254,1.460,0,1508629,1023214,176936,134044,0,174400,134044,0,0,35
T4,EarlyBranch,rv32im_zicsr,qrcode-bitwise-L,986040,695003,1.419,-,-,5130440,3598138,1.426,0,986061,695019,92174,93366,0,105467,93366,0,0,35
T4,EarlyBranch,rv32im_zicsr,qrcode-bitwise-M,1044343,746678,1.399,-,-,5130440,3598138,1.426,0,1044364,746694,92548,100215,0,104872,100215,0,0,35
T4,EarlyBranch,rv32im_zicsr,qrcode-bitwise-Q,1344939,946013,1.422,-,-,5130440,3598138,1.426,0,1344960,946029,133824,126946,0,138126,126946,0,0,35
T4,EarlyBranch,rv32im_zicsr,qrcode-bitwise-H,1611223,1114075,1.446,-,-,5130440,3598138,1.426,0,1611244,1114091,176936,147078,0,173104,147078,0,0,35
```

</details>

**Reference comparison.** The archived CSV contains 60 rows. All 12 matching rows in the [task README reference table](https://github.com/roywatermelon11370/ca2026-mycpu/blob/f26de98fa7d830c7059ce6d3ed5aac080b6776b9/4-pipeline/README.md) agree with the CSV across all 96 directly comparable data cells (zero mismatches). This comparison covers the README-listed rows and fields, not the entire CSV or a new regression after the December 26 revision.

### Personalized questions

#### Q1 — Wait States

Original file: [b31119b — original prediction/plan](https://github.com/roywatermelon11370/ca2026-mycpu/blob/b31119b9a25c30fec91da5be86cf971b04a24ed9/notes/t4-q1.md). Measurement source: `notes/t4-q1-results.md`.

**Prediction comparison:** estimated 592077 timed cycles and CPI 2.436; actual 594052 and 2.444. Redirect-only I-side wait estimate 174036 vs measured 189537; D-side wait matches 96503. The decreases in load-use and flush counts reflect overlap and priority classification. HPM counts are kept separate from the timed benchmark region.

##### Configuration and command

- Assigned variant: `EarlyBranch`
- `I_WAIT=4`, `D_WAIT=1`
- Architecture: RV32IM_Zicsr

```bash
make -C 4-pipeline bench-one I_WAIT=4 D_WAIT=1 VARIANT=EarlyBranch \
    BENCH_OUT="$(pwd)/build/logs/personal/questions/t4-q1.csv"
```

##### Dhrystone measurements

The baseline is the matching default EarlyBranch row of `build/bench/t4.csv`.

| Metric | Default | I_WAIT=4, D_WAIT=1 | Difference |
|---|---:|---:|---:|
| Cycles | 321538 | 594052 | 272514 |
| Instret | 243020 | 243020 | 0 |
| CPI | 1.323 | 2.444 | 1.121 |
| DMIPS/MHz × 1000 | 885 | 479 | -406 |
| Run cycles | 364665 | 673292 | 308627 |
| Run instret | 273127 | 273347 | 220 |
| HPM cycles | 321582 | 594118 | 272536 |
| HPM instret | 243041 | 243041 | 0 |
| hpm1 | 0 | 0 | 0 |
| hpm2 | 43509 | 43509 | 0 |
| hpm3 | 0 | 0 | 0 |
| hpm4 | 35000 | 25500 | -9500 |
| hpm5 | 43509 | 39509 | -4000 |
| hpm6 | 0 | 189537 | 189537 |
| hpm7 | 0 | 96503 | 96503 |
| hpm8 | 32 | 28 | -4 |
| Exit | 0 | 0 | – |

The reported CPI increases by approximately 84.7%. The HPM partition
delta is 272536 cycles, the sum of the changes in events 1, 4, 5, 6, 7
and 8. Benchmark-region counts and HPM-region counts are kept separate.

##### Other benchmark rows from the assigned run

| Benchmark | Cycles | Instret | CPI | Exit |
|---|---:|---:|---:|---:|
| duremark | 2205536 | 921133 | 2.394 | 0 |
| qrcode-table-L | 1493897 | 630122 | 2.371 | 0 |
| qrcode-table-M | 1507242 | 637716 | 2.364 | 0 |
| qrcode-table-Q | 1967361 | 825486 | 2.383 | 0 |
| qrcode-table-H | 2446799 | 1023198 | 2.391 | 0 |
| qrcode-bitwise-L | 1629902 | 695003 | 2.345 | 0 |
| qrcode-bitwise-M | 1735193 | 746678 | 2.324 | 0 |
| qrcode-bitwise-Q | 2219661 | 946013 | 2.346 | 0 |
| qrcode-bitwise-H | 2634065 | 1114075 | 2.364 | 0 |

All ten benchmark rows completed with exit code 0.

##### Evidence

- `build/bench/t4.csv`
- `build/logs/personal/questions/t4-q1.log`
- `build/logs/personal/questions/t4-q1.csv`

#### Q2 — One Hazard, Three Variants

Original file: [b31119b — original prediction/plan](https://github.com/roywatermelon11370/ca2026-mycpu/blob/b31119b9a25c30fec91da5be86cf971b04a24ed9/notes/t4-q2.md). Measurement source: `notes/t4-q2-results.md`.

**Prediction comparison:** predicted and observed loop cycles are 98/88/79 for Stall/Forward/EarlyBranch. Expected stall cycles 2/1/1 and taken-loop flush gaps 2/2/1 exactly match the observed retire-log intervals and waveform stalls.

##### Configuration

- Program: `hazard-load-load`, RV32IM_Zicsr
- Assigned sequence: load-load (address)
- Loop iterations: 10
- Variants: Stall, Forward, EarlyBranch
- I_WAIT = 0, D_WAIT = 0

```bash
make -C software hazard-load-load ARCH=rv32im_zicsr
for v in Stall Forward EarlyBranch; do
    make -C 4-pipeline sim VARIANT="$v" I_WAIT=0 D_WAIT=0 \
        ELF=../build/sw/mycpu/rv32im_zicsr/hazard-load-load.elf \
        SIM_ARGS="+retire-log=$(pwd)/build/logs/personal/questions/t4-q2-$v-retire.log +trace=$(pwd)/build/logs/personal/questions/t4-q2-$v.fst"
done
```

##### Disassembly and memory addresses

```asm
80000068 <loop>:
80000068: lw   a1,8(t2)
8000006c: lw   s0,0(a1)
80000070: addi t0,t0,-1
80000074: nop
80000078: nop
8000007c: bnez t0,80000068 <loop>
```

| Load | PC | Address read | Destination value |
|---|---|---|---|
| Producer | `0x80000068` | `0x80001CB8` | `a1 = 0x80001CBC` |
| Consumer | `0x8000006C` | `0x80001CBC` | `s0 = 0x0000002A` (42) |

Both records occur ten times on each variant, and the consumer reads 42
in every iteration.

##### Measured results (from the retire logs)

| Metric | Stall | Forward | EarlyBranch |
|---|---:|---:|---:|
| Stall cycles per load pair | 2 | 1 | 1 |
| Load-use stall cycles, 10 pairs | 20 | 10 | 10 |
| Taken loop branches | 9 | 9 | 9 |
| Flush cycles per taken loop branch | 2 | 2 | 1 |
| Taken-loop branch flush cycles | 18 | 18 | 9 |
| Retired loop instructions | 60 | 60 | 60 |
| Loop cycles | 98 | 88 | 79 |
| Loop CPI | 1.633 | 1.467 | 1.317 |
| Whole-program cycles | 185 | 153 | 137 |
| Whole-program instret | 102 | 102 | 102 |
| Whole-program exit | 0 | 0 | 0 |

All three loop-level measurements match the original prediction.
The two loads themselves do not cause a flush; the flush gaps occur after
the taken loop branches. The whole-program measurements also include
startup, initialization, return, and exit instructions.

##### Retire-log excerpt and cycle positions

In each variant the first producer/consumer pair contains these records:

```text
pc=80000068 inst=0083a583 next=8000006c rd=11 val=80001cbc mem=r:80001cb8:4:80001cbc csr=- trap=- halt=0 mip=-
idle N
pc=8000006c inst=0005a403 next=80000070 rd=8 val=0000002a mem=r:80001cbc:4:0000002a csr=- trap=- halt=0 mip=-
```

The actual `N` is 2 on Stall and 1 on Forward and EarlyBranch for all ten
pairs. The following cycle indices are zero-based.

| Variant | First producer retire cycle | First consumer retire cycle | Last loop branch retire cycle |
|---|---:|---:|---:|
| Stall | 60 | 63 | 157 |
| Forward | 46 | 48 | 133 |
| EarlyBranch | 42 | 44 | 120 |

The loop cycle count is the inclusive interval from the first producer
retirement to the final loop branch retirement. The waveform files have
been generated; capture the corresponding ID stall intervals in GTKWave.

##### Waveform evidence

| Variant | Load-use stall interval (simulation time) | Clock cycles |
|---|---|---:|
| Stall | 3813–3817 ps | 2 |
| Forward | 3785–3787 ps | 1 |
| EarlyBranch | 3777–3779 ps | 1 |

The waveforms show the dependent load at `0x8000006C` held in ID while
the producer at `0x80000068` progresses through the pipeline. Each
simulation clock cycle spans 2 ps in the trace.

**Figure: Stall — dependent load in ID for two extra cycles.**

![Stall: 2 cycles](https://raw.githubusercontent.com/roywatermelon11370/ca2026-mycpu/main/notes/screenshots/t4-q2/01-stall-load-use-2-cycles.png)

*Stall: 2 cycles*

**Figure: Forward — dependent load in ID for one extra cycle.**

![Forward: 1 cycle](https://raw.githubusercontent.com/roywatermelon11370/ca2026-mycpu/main/notes/screenshots/t4-q2/02-forward-load-use-1-cycle.png)

*Forward: 1 cycle*

**Figure: EarlyBranch — dependent load in ID for one extra cycle.**

![EarlyBranch: 1 cycle](https://raw.githubusercontent.com/roywatermelon11370/ca2026-mycpu/main/notes/screenshots/t4-q2/03-earlybranch-load-use-1-cycle.png)

*EarlyBranch: 1 cycle*

##### Evidence files

- `build/logs/personal/questions/t4-q2-Stall-retire.log`
- `build/logs/personal/questions/t4-q2-Forward-retire.log`
- `build/logs/personal/questions/t4-q2-EarlyBranch-retire.log`
- `build/logs/personal/questions/t4-q2-Stall.fst`
- `build/logs/personal/questions/t4-q2-Forward.fst`
- `build/logs/personal/questions/t4-q2-EarlyBranch.fst`
- `build/sw/mycpu/rv32im_zicsr/hazard-load-load.dis`

#### Q3 — Serialization

Original file: [b31119b — original prediction/plan](https://github.com/roywatermelon11370/ca2026-mycpu/blob/b31119b9a25c30fec91da5be86cf971b04a24ed9/notes/t4-q3.md). Measurement source: `notes/t4-q3-results.md`.

**Prediction comparison:** all measured loop CPIs equal the original 2.16/2.16/1.98 predictions. Four serialization cycles per CSR are inferred from the retire gaps and RTL, not direct counter samples.

Reproduction:
```bash
make -C software csr-serial-loop ARCH=rv32im_zicsr
for v in Stall Forward EarlyBranch; do
    make -C 4-pipeline sim VARIANT="$v" I_WAIT=0 D_WAIT=0 \
      ELF=../build/sw/mycpu/rv32im_zicsr/csr-serial-loop.elf \
      SIM_ARGS="+retire-log=$(pwd)/build/logs/personal/questions/t4-q3-$v-retire.log"
done
```

##### Configuration

- Assigned CSR: `mhpmcounter3`
- Test program: `software/programs/csr-serial-loop/main.S`
- Architecture: RV32IM_Zicsr
- Variants: Stall, Forward, EarlyBranch
- Loop iterations: 10
- I_WAIT = 0, D_WAIT = 0

The program selects event 1 (divider busy) with `mhpmevent3` and clears
the low and high halves of `mhpmcounter3`. There is no division in the loop.

##### Disassembly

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

##### Measured Results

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

##### Retirement Evidence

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

##### Explanation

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

##### Evidence Files

The raw simulation and retirement logs are under
`build/logs/personal/questions/`:

- `t4-q3-Stall.log` and `t4-q3-Stall-retire.log`
- `t4-q3-Forward.log` and `t4-q3-Forward-retire.log`
- `t4-q3-EarlyBranch.log` and `t4-q3-EarlyBranch-retire.log`

Disassembly: `build/sw/mycpu/rv32im_zicsr/csr-serial-loop.dis`.

The measurements use the retirement logs; no waveform was captured for
this question. The T4 Q3 question requires measured CPI and an explanation
of serialization, unlike T4 Q2, which explicitly requires a waveform.

## T5 — AXI4-Lite SoC

### Implementation and evidence

The SoC attaches the pipeline through AXI4-Lite masters and a crossbar to RAM and device slaves. Each VALID/READY pair forms a transfer; responses must match the corresponding request.

#### Exercises 5.1 and 5.4 — Master handshake and synchronous RAM read

Sources: [Axi4LiteMaster.scala](https://github.com/roywatermelon11370/ca2026-mycpu/blob/f26de98fa7d830c7059ce6d3ed5aac080b6776b9/5-soc/src/main/scala/mycpu/soc/Axi4LiteMaster.scala) and [Axi4LiteSlave.scala](https://github.com/roywatermelon11370/ca2026-mycpu/blob/f26de98fa7d830c7059ce6d3ed5aac080b6776b9/5-soc/src/main/scala/mycpu/soc/Axi4LiteSlave.scala).

Q2 shows data address 0x8000257C accepted on AR during 210473–210475 ps, then R at 210481–210483 ps. Instruction fetch 0x80000B24 accepts AR at 210475–210477 ps and receives R at 210483–210485 ps. The simulation clock is 2 ps; both transfers take four cycles with RAM_WAIT=3. The following fetch can accept its AR while the previous response transfers, so matching the address and response matters.

#### Exercises 5.2 and 5.3 — Routing RAM and device stores

Source: [Axi4LiteXbar.scala](https://github.com/roywatermelon11370/ca2026-mycpu/blob/f26de98fa7d830c7059ce6d3ed5aac080b6776b9/5-soc/src/main/scala/mycpu/soc/Axi4LiteXbar.scala).

Q3's RAM port (slave 7) accepts AW/W at 3857–3859 ps and B at 3859–3861 ps. The VGA wrapper (slave 4) accepts AW/W at 4157–4159 ps and B at 4161–4163 ps. Measured latencies are one and two cycles. The intermediate device write follows from the wrapper implementation, not a directly displayed MemPort signal. Readback and retire gaps independently confirm the comparison.

#### Exercise 5.5 — Protocol checker (bug fix)

[Axi4LiteChecker.scala, lines 87–89](https://github.com/roywatermelon11370/ca2026-mycpu/blob/e0681c0e1c3295c1edb596a07b284fc024883814/5-soc/src/main/scala/mycpu/soc/Axi4LiteChecker.scala#L87-L89)

```scala
  val datas_next     = datas + io.axi.w.fire - (b_fire && datas =/= 0.U)
  reads     := reads_next
  addresses := addresses_next
```

The original outstanding-data count decremented on BVALID alone; the correction uses b_fire, meaning BVALID and BREADY are both high. When BVALID is held but BREADY is low, no response has been transferred, so the count cannot decrease. The saved checker specs pass the VALID-hold and premature-B rejection checks. The Q3 examples show valid handshakes, but do not directly reproduce the old checker fault under B backpressure. No pre-fix trace is retained.

The archived SoC suite and ISA/co-simulation tests had failures; individual successful experiments do not establish full SoC correctness.

### Public verification

Saved batch: `build/logs/20261220-121426/` (Dec 20–21), before the Dec 26 T3/T4 revision.

| Command | Archived status |
|---|---|
| `make -C 5-soc test` | FAIL |
| `make -C 5-soc test-riscv-tests` | FAIL |
| `make -C 5-soc test-programs` | PASS |
| `make -C 5-soc check-rv32emu` | PASS |
| `make -C 5-soc cosim-programs` | FAIL |
| `make -C 5-soc act4` | FAIL |
| `make -C 5-soc check-vga` | PASS |
| `make -C 5-soc check-qr` | FAIL |
| `make -C 5-soc check-shell` | FAIL |

Exact `make test` summary:

```text
[info] Tests: succeeded 97, failed 19, canceled 0, ignored 0, pending 0
```

Nineteen tests failed, including boot/ISA/co-simulation behavior. Co-simulation repeatedly failed at instruction 15 (cycle 30). ACT4 was blocked by the external checkout; QR failed because uv was missing, and shell also had an output mismatch. Successful benchmarks do not override these failures. No complete passing post-revision result is retained.

#### Mutation tests (expected failures)

The following saved injected-defect tests are expected to fail. The actual summaries show the recorded test failures.

| Command | Actual unit-test summary |
|---|---|
| `make -C 5-soc test-riscv-tests MUTANT=no-decerr` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 5-soc test-riscv-tests MUTANT=ram-wstrb-reversed` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 5-soc test-riscv-tests MUTANT=sra` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 5-soc test-riscv-tests MUTANT=uart-no-hold` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |
| `make -C 5-soc test-riscv-tests MUTANT=vga-no-id` | [info] Tests: succeeded 0, failed 1, canceled 0, ignored 0, pending 0 |

<details>
<summary>Command-produced output excerpts</summary>

**`make -C 5-soc test`**

```text
[info]   + rv32ui: 0 of 40 passed 
[info]   + rv32um: 0 of 8 passed 
[info]   + t3mi: 0 of 9 passed 
[info]   + t5bus: 0 of 4 passed 
[info]   + rv32ui: 0 of 40 passed 
[info]   + rv32um: 0 of 8 passed 
[info]   + t3mi: 0 of 9 passed 
[info]   + t5bus: 0 of 4 passed 
[info]   + rv32ui: 0 of 40 passed 
[info]   + rv32um: 0 of 8 passed 
[info]   + t3mi: 0 of 9 passed 
[info]   + t5bus: 0 of 4 passed
```

**`make -C 5-soc test-riscv-tests`**

```text
[info]   + rv32ui: 0 of 40 passed 
[info]   + rv32um: 0 of 8 passed 
[info]   + t3mi: 0 of 9 passed 
[info]   + t5bus: 0 of 4 passed 
[info]   + rv32ui: 0 of 40 passed 
[info]   + rv32um: 0 of 8 passed 
[info]   + t3mi: 0 of 9 passed 
[info]   + t5bus: 0 of 4 passed 
[info]   + rv32ui: 0 of 40 passed 
[info]   + rv32um: 0 of 8 passed 
[info]   + t3mi: 0 of 9 passed 
[info]   + t5bus: 0 of 4 passed
```

**`make -C 5-soc test-programs`**

```text
check-model (expected): PASS (20 programs, T5, rv32im_zicsr)
```

**`make -C 5-soc check-rv32emu`**

```text
check-model (rv32emu): PASS (17 programs, T5, rv32im_zicsr)
```

**`make -C 5-soc cosim-programs`**

```text
[info] FAIL fibonacci: instruction 15 (cycle 30):
[info] FAIL quicksort: instruction 15 (cycle 30):
[... 13 intervening program-result lines omitted; see original log ...]
[info] FAIL quiz-nn: instruction 15 (cycle 30):
[info] FAIL quiz-enc: instruction 16 (cycle 31):
```

**`make -C 5-soc act4`**

```text
act4: /mnt/c/Projects/CA_HW3/ca2026-mycpu/externals/riscv-arch-test has local changes:
?? tests/priv/ExceptionsVx/
make[1]: *** [Makefile:171: check-pin] Error 1
make: *** [Makefile:165: act4] Error 2
```

**`make -C 5-soc check-vga`**

```text
RUN     vgatest.elf: 1 frame(s), cycles=1609902 instret=679703
  RUN     nyancat.elf: 1 frame(s), cycles=1609369 instret=513514
  PASS    vgatest-1: equals the golden frame
  PASS    nyancat-1: equals the golden frame
  RUN     vgatest.elf: 1 frame(s), cycles=1609902 instret=679703
  RUN     nyancat.elf: 1 frame(s), cycles=1609369 instret=513514
  PASS    vgatest-1: differs from the golden frame, as it must
  PASS    nyancat-1: differs from the golden frame, as it must
```

**`make -C 5-soc check-qr`**

```text
RUN     qrcode-vga.elf: 6 frame(s), cycles=13368065 instret=5300211
  FAIL    the QR decoder failed (exit 127):
          /mnt/c/Projects/CA_HW3/ca2026-mycpu/sim/tests/vga-frames.sh: line 111: uv: command not found
make: *** [../sim/vga.mk:152: check-qr] Error 1
```

**`make -C 5-soc check-shell`**

```text
RUN     console on PUTC: exit 5, cycles=16477793 instret=7531299
  FAIL    console on PUTC: the text differs from /mnt/c/Projects/CA_HW3/ca2026-mycpu/5-soc/tests/shell/expected.txt:
  RUN     console on the UART: exit 5, cycles=17164916 instret=7913652
  FAIL    console on the UART: the text differs from /mnt/c/Projects/CA_HW3/ca2026-mycpu/5-soc/tests/shell/expected.txt:
  FAIL    the QR decoder failed (exit 127):
          /mnt/c/Projects/CA_HW3/ca2026-mycpu/sim/tests/vga-frames.sh: line 111: uv: command not found
  FAIL    the QR decoder failed (exit 127):
          /mnt/c/Projects/CA_HW3/ca2026-mycpu/sim/tests/vga-frames.sh: line 111: uv: command not found
  PASS    qr-classic: equals the golden frame
  PASS    nyancat-1: equals the golden frame
make: *** [Makefile:204: check-shell] Error 1
```

</details>

### Benchmark report

Recorded source: `build/bench/t5.csv`. Timed-region cycles/instret differ from whole-run and HPM counters.

| Variant | Architecture | Benchmark | Cycles | Instret | CPI | Exit |
|---|---|---|---:|---:|---:|---:|
| Stall | rv32i_zicsr | dhrystone | 592545 | 244520 | 2.423 | 0 |
| Stall | rv32i_zicsr | duremark | 4265194 | 1909832 | 2.233 | 0 |
| Stall | rv32i_zicsr | qrcode-table-L | 2220584 | 1071305 | 2.073 | 0 |
| Stall | rv32im_zicsr | dhrystone | 588045 | 243020 | 2.420 | 0 |
| Stall | rv32im_zicsr | duremark | 2060586 | 921133 | 2.237 | 0 |
| Stall | rv32im_zicsr | qrcode-table-L | 1489058 | 630122 | 2.363 | 0 |
| Forward | rv32i_zicsr | dhrystone | 483045 | 244520 | 1.975 | 0 |
| Forward | rv32i_zicsr | duremark | 3491741 | 1909832 | 1.828 | 0 |
| Forward | rv32i_zicsr | qrcode-table-L | 1820626 | 1071305 | 1.699 | 0 |
| Forward | rv32im_zicsr | dhrystone | 481545 | 243020 | 1.982 | 0 |
| Forward | rv32im_zicsr | duremark | 1736373 | 921133 | 1.885 | 0 |
| Forward | rv32im_zicsr | qrcode-table-L | 1145968 | 630122 | 1.819 | 0 |
| EarlyBranch | rv32i_zicsr | dhrystone | 442542 | 244520 | 1.810 | 0 |
| EarlyBranch | rv32i_zicsr | duremark | 3353664 | 1909832 | 1.756 | 0 |
| EarlyBranch | rv32i_zicsr | qrcode-table-L | 1683218 | 1071305 | 1.571 | 0 |
| EarlyBranch | rv32im_zicsr | dhrystone | 441042 | 243020 | 1.815 | 0 |
| EarlyBranch | rv32im_zicsr | duremark | 1686780 | 921133 | 1.831 | 0 |
| EarlyBranch | rv32im_zicsr | qrcode-table-L | 1117811 | 630122 | 1.774 | 0 |

<details>
<summary>Original benchmark CSV (60 rows)</summary>

```csv
task,variant,arch,benchmark,cycles,instret,cpi,score,score_unit,run_cycles,run_instret,run_cpi,exit,hpm_cycles,hpm_instret,hpm1,hpm2,hpm3,hpm4,hpm5,hpm6,hpm7,hpm8
T5,Stall,rv32i_zicsr,dhrystone,592545,244520,2.423,480,DMIPS/MHz*1000,683077,285842,2.390,0,592599,244541,0,43509,0,121000,87018,43509,96503,28
T5,Stall,rv32i_zicsr,duremark,4265194,1909832,2.233,4689,DureMark/MHz*1000,4357420,1951750,2.233,0,4265479,1909846,0,396716,0,832878,793432,396716,332555,52
T5,Stall,rv32i_zicsr,qrcode-table-L,2220584,1071305,2.073,-,-,11636078,5613037,2.073,0,2220608,1071321,0,194121,0,439799,388242,194121,127091,34
T5,Stall,rv32i_zicsr,qrcode-table-M,2200430,1061124,2.074,-,-,11636078,5613037,2.073,0,2200454,1061140,0,189879,0,438621,379758,189879,131022,34
T5,Stall,rv32i_zicsr,qrcode-table-Q,3005499,1455942,2.064,-,-,11636078,5613037,2.073,0,3005523,1455958,0,266083,0,583252,532166,266083,168030,34
T5,Stall,rv32i_zicsr,qrcode-table-H,3869288,1881629,2.056,-,-,11636078,5613037,2.073,0,3869312,1881645,0,348306,0,737216,696612,348306,205499,34
T5,Stall,rv32i_zicsr,qrcode-bitwise-L,2350434,1136195,2.069,-,-,12389618,5995016,2.067,0,2350458,1136211,0,204077,0,477553,408154,204077,124429,34
T5,Stall,rv32i_zicsr,qrcode-bitwise-M,2414918,1170095,2.064,-,-,12389618,5995016,2.067,0,2414942,1170111,0,206324,0,498696,412648,206324,127129,34
T5,Stall,rv32i_zicsr,qrcode-bitwise-Q,3243625,1576474,2.058,-,-,12389618,5995016,2.067,0,3243649,1576490,0,284323,0,650339,568646,284323,163817,34
T5,Stall,rv32i_zicsr,qrcode-bitwise-H,4046511,1972502,2.051,-,-,12389618,5995016,2.067,0,4046535,1972518,0,361340,0,787825,722680,361340,202138,34
T5,Stall,rv32im_zicsr,dhrystone,588045,243020,2.420,483,DMIPS/MHz*1000,661673,273356,2.421,0,588099,243041,0,43509,0,118000,87018,43509,96503,28
T5,Stall,rv32im_zicsr,duremark,2060586,921133,2.237,9705,DureMark/MHz*1000,2116197,941360,2.248,0,2060871,921147,0,142033,0,383438,284066,142033,330135,52
T5,Stall,rv32im_zicsr,qrcode-table-L,1489058,630122,2.363,-,-,7683538,3217231,2.388,0,1489082,630138,92174,83410,0,386424,166820,83410,130082,34
T5,Stall,rv32im_zicsr,qrcode-table-M,1505529,637716,2.361,-,-,7683538,3217231,2.388,0,1505553,637732,92548,83770,0,390250,167540,83770,133679,34
T5,Stall,rv32im_zicsr,qrcode-table-Q,1966182,825486,2.382,-,-,7683538,3217231,2.388,0,1966206,825502,133824,108706,0,508756,217412,108706,171972,34
T5,Stall,rv32im_zicsr,qrcode-table-H,2448302,1023198,2.393,-,-,7683538,3217231,2.388,0,2448326,1023214,176936,134044,0,635155,268088,134044,210855,34
T5,Stall,rv32im_zicsr,qrcode-bitwise-L,1618911,695003,2.329,-,-,8437127,3599071,2.344,0,1618935,695019,92173,93366,0,424208,186732,93366,127403,34
T5,Stall,rv32im_zicsr,qrcode-bitwise-M,1720020,746678,2.304,-,-,8437127,3599071,2.344,0,1720044,746694,92547,100215,0,450355,200430,100215,129769,34
T5,Stall,rv32im_zicsr,qrcode-bitwise-Q,2204319,946013,2.330,-,-,8437127,3599071,2.344,0,2204343,946029,133823,126946,0,575876,253892,126946,167743,34
T5,Stall,rv32im_zicsr,qrcode-bitwise-H,2625553,1114075,2.357,-,-,8437127,3599071,2.344,0,2625577,1114091,176935,147078,0,685803,294156,147078,207480,34
T5,Forward,rv32i_zicsr,dhrystone,483045,244520,1.975,589,DMIPS/MHz*1000,562191,285421,1.970,0,483099,244541,0,43509,0,11500,87018,43509,96503,28
T5,Forward,rv32i_zicsr,duremark,3491741,1909832,1.828,5727,DureMark/MHz*1000,3567696,1951380,1.828,0,3491984,1909846,0,396716,0,59383,793432,396716,332555,52
T5,Forward,rv32i_zicsr,qrcode-table-L,1820626,1071305,1.699,-,-,9566894,5611225,1.705,0,1820650,1071321,0,194121,0,39841,388242,194121,127091,34
T5,Forward,rv32i_zicsr,qrcode-table-M,1801894,1061124,1.698,-,-,9566894,5611225,1.705,0,1801918,1061140,0,189879,0,40085,379758,189879,131022,34
T5,Forward,rv32i_zicsr,qrcode-table-Q,2473953,1455942,1.699,-,-,9566894,5611225,1.705,0,2473977,1455958,0,266083,0,51706,532166,266083,168030,34
T5,Forward,rv32i_zicsr,qrcode-table-H,3195015,1881629,1.698,-,-,9566894,5611225,1.705,0,3195039,1881645,0,348306,0,62943,696612,348306,205499,34
T5,Forward,rv32i_zicsr,qrcode-bitwise-L,1911762,1136195,1.683,-,-,10099932,5993160,1.685,0,1911786,1136211,0,204077,0,38881,408154,204077,124429,34
T5,Forward,rv32i_zicsr,qrcode-bitwise-M,1954786,1170095,1.671,-,-,10099932,5993160,1.685,0,1954810,1170111,0,206324,0,38564,412648,206324,127129,34
T5,Forward,rv32i_zicsr,qrcode-bitwise-Q,2643367,1576474,1.677,-,-,10099932,5993160,1.685,0,2643391,1576490,0,284323,0,50081,568646,284323,163817,34
T5,Forward,rv32i_zicsr,qrcode-bitwise-H,3320342,1972502,1.683,-,-,10099932,5993160,1.685,0,3320366,1972518,0,361340,0,61656,722680,361340,202138,34
T5,Forward,rv32im_zicsr,dhrystone,481545,243020,1.982,590,DMIPS/MHz*1000,546134,273312,1.998,0,481599,243041,0,43509,0,11500,87018,43509,96503,28
T5,Forward,rv32im_zicsr,duremark,1736373,921133,1.885,11518,DureMark/MHz*1000,1781618,941356,1.893,0,1736616,921147,0,142033,0,59183,284066,142033,330135,52
T5,Forward,rv32im_zicsr,qrcode-table-L,1145968,630122,1.819,-,-,5920346,3217143,1.840,0,1145992,630138,92174,83410,0,43334,166820,83410,130082,34
T5,Forward,rv32im_zicsr,qrcode-table-M,1158504,637716,1.817,-,-,5920346,3217143,1.840,0,1158528,637732,92548,83770,0,43225,167540,83770,133679,34
T5,Forward,rv32im_zicsr,qrcode-table-Q,1513644,825486,1.834,-,-,5920346,3217143,1.840,0,1513668,825502,133824,108706,0,56218,217412,108706,171972,34
T5,Forward,rv32im_zicsr,qrcode-table-H,1882096,1023198,1.839,-,-,5920346,3217143,1.840,0,1882120,1023214,176936,134044,0,68949,268088,134044,210855,34
T5,Forward,rv32im_zicsr,qrcode-bitwise-L,1237076,695003,1.780,-,-,6453117,3598983,1.793,0,1237100,695019,92173,93366,0,42373,186732,93366,127403,34
T5,Forward,rv32im_zicsr,qrcode-bitwise-M,1311368,746678,1.756,-,-,6453117,3598983,1.793,0,1311392,746694,92547,100215,0,41703,200430,100215,129769,34
T5,Forward,rv32im_zicsr,qrcode-bitwise-Q,1683035,946013,1.779,-,-,6453117,3598983,1.793,0,1683059,946029,133823,126946,0,54592,253892,126946,167743,34
T5,Forward,rv32im_zicsr,qrcode-bitwise-H,2007411,1114075,1.802,-,-,6453117,3598983,1.793,0,2007435,1114091,176935,147078,0,67661,294156,147078,207480,34
T5,EarlyBranch,rv32i_zicsr,dhrystone,442542,244520,1.810,643,DMIPS/MHz*1000,512284,285374,1.795,0,442590,244541,0,43509,0,35000,23009,43509,96503,28
T5,EarlyBranch,rv32i_zicsr,duremark,3353664,1909832,1.756,5963,DureMark/MHz*1000,3421667,1951487,1.753,0,3353885,1909846,0,396716,0,327609,387101,396716,332555,58
T5,EarlyBranch,rv32i_zicsr,qrcode-table-L,1683218,1071305,1.571,-,-,8811053,5611450,1.570,0,1683240,1071321,0,194121,0,100752,189921,194121,127091,34
T5,EarlyBranch,rv32i_zicsr,qrcode-table-M,1668093,1061124,1.572,-,-,8811053,5611450,1.570,0,1668115,1061140,0,189879,0,100690,185350,189879,131022,34
T5,EarlyBranch,rv32i_zicsr,qrcode-table-Q,2282851,1455942,1.568,-,-,8811053,5611450,1.570,0,2282873,1455958,0,266083,0,131532,261236,266083,168030,34
T5,EarlyBranch,rv32i_zicsr,qrcode-table-H,2942240,1881629,1.564,-,-,8811053,5611450,1.570,0,2942262,1881645,0,348306,0,163435,343343,348306,205499,34
T5,EarlyBranch,rv32i_zicsr,qrcode-bitwise-L,1763532,1136195,1.552,-,-,9280872,5993301,1.549,0,1763554,1136211,0,204077,0,99792,199011,204077,124429,34
T5,EarlyBranch,rv32i_zicsr,qrcode-bitwise-M,1802881,1170095,1.541,-,-,9280872,5993301,1.549,0,1802903,1170111,0,206324,0,99169,200136,206324,127129,34
T5,EarlyBranch,rv32i_zicsr,qrcode-bitwise-Q,2432276,1576474,1.543,-,-,9280872,5993301,1.549,0,2432298,1576490,0,284323,0,129907,277727,284323,163817,34
T5,EarlyBranch,rv32i_zicsr,qrcode-bitwise-H,3053224,1972502,1.548,-,-,9280872,5993301,1.549,0,3053246,1972518,0,361340,0,162148,355068,361340,202138,34
T5,EarlyBranch,rv32im_zicsr,dhrystone,441042,243020,1.815,645,DMIPS/MHz*1000,498820,273313,1.825,0,441090,243041,0,43509,0,35000,23009,43509,96503,28
T5,EarlyBranch,rv32im_zicsr,duremark,1686780,921133,1.831,11856,DureMark/MHz*1000,1728358,941382,1.836,0,1687001,921147,0,142033,0,163009,130619,142033,330135,58
T5,EarlyBranch,rv32im_zicsr,qrcode-table-L,1117811,630122,1.774,-,-,5758410,3217166,1.790,0,1117833,630138,92174,83410,0,106436,75559,83410,130082,34
T5,EarlyBranch,rv32im_zicsr,qrcode-table-M,1130118,637716,1.772,-,-,5758410,3217166,1.790,0,1130140,637732,92548,83770,0,106402,75975,83770,133679,34
T5,EarlyBranch,rv32im_zicsr,qrcode-table-Q,1478932,825486,1.792,-,-,5758410,3217166,1.790,0,1478954,825502,133824,108706,0,139760,99156,108706,171972,34
T5,EarlyBranch,rv32im_zicsr,qrcode-table-H,1842356,1023198,1.801,-,-,5758410,3217166,1.790,0,1842378,1023214,176936,134044,0,174400,122895,134044,210855,34
T5,EarlyBranch,rv32im_zicsr,qrcode-bitwise-L,1198092,695003,1.724,-,-,6228562,3599028,1.731,0,1198114,695019,92173,93366,0,105467,84652,93366,127403,34
T5,EarlyBranch,rv32im_zicsr,qrcode-bitwise-M,1264873,746678,1.694,-,-,6228562,3599028,1.731,0,1264895,746694,92547,100215,0,104872,90764,100215,129769,34
T5,EarlyBranch,rv32im_zicsr,qrcode-bitwise-Q,1628329,946013,1.721,-,-,6228562,3599028,1.731,0,1628351,946029,133823,126946,0,138126,115650,126946,167743,34
T5,EarlyBranch,rv32im_zicsr,qrcode-bitwise-H,1953323,1114075,1.753,-,-,6228562,3599028,1.731,0,1953345,1114091,176935,147078,0,173104,134623,147078,207480,34
```

</details>

**Reference comparison.** The archived CSV contains 60 rows. All 9 matching rows in the [task README reference table](https://github.com/roywatermelon11370/ca2026-mycpu/blob/f26de98fa7d830c7059ce6d3ed5aac080b6776b9/5-soc/README.md) agree with the CSV across all 18 directly comparable data cells (zero mismatches). The T5 README provides `instret` and `hpm2` only for those rows; cycles, CPI and bus waits are evaluated using the personalized measurements below.

### Personalized questions

#### Q1 — The Price of the Bus

Original file: [b31119b — original prediction/plan](https://github.com/roywatermelon11370/ca2026-mycpu/blob/b31119b9a25c30fec91da5be86cf971b04a24ed9/notes/t5-q1.md). Measurement source: `notes/t5-q1-results.md`.

**Prediction comparison (HPM window):**

| Variant | Predicted hpm_cycles | Actual hpm_cycles | Actual − predicted |
|---|---:|---:|---:|
| EarlyBranch | 1125685 | 1117833 | −7852 |
| Forward | 1145992 | 1145992 | 0 |

Both variants introduce the predicted hpm6=83410 and hpm7=130082. EarlyBranch's error is exactly 7851 fewer flush cycles and one fewer other cycle; Forward matches the prediction. These values come from the archived baseline CSV.

Reproduction: 
```bash
make -C 4-pipeline bench
make -C 5-soc bench
grep 'qrcode-table-L' build/bench/t4.csv build/bench/t5.csv
```

##### Configuration and evidence origin

- Assigned benchmark: `qrcode-table-L`
- Assigned variant: `EarlyBranch`
- Additional comparison variant: `Forward`
- Same architecture in each comparison: RV32IM_Zicsr

These measurements were extracted from the existing T4 and T5 baseline
benchmark CSVs, not rerun by the personal verification script.
The T5 benchmark CSV was completed on 2026-12-21, after the T5 Q1
prediction commit was pushed on 2026-12-20 (local timestamps).

##### Assigned variant: EarlyBranch

| Metric | T4 | T5 | Difference |
|---|---:|---:|---:|
| Cycles | 912172 | 1117811 | 205639 |
| Instret | 630122 | 630122 | 0 |
| CPI | 1.448 | 1.774 | 0.326 |
| HPM cycles | 912193 | 1117833 | 205640 |
| HPM instret | 630138 | 630138 | 0 |
| hpm1 | 92174 | 92174 | 0 |
| hpm2 | 83410 | 83410 | 0 |
| hpm3 | 0 | 0 | 0 |
| hpm4 | 106436 | 106436 | 0 |
| hpm5 | 83410 | 75559 | -7851 |
| hpm6 | 0 | 83410 | 83410 |
| hpm7 | 0 | 130082 | 130082 |
| hpm8 | 35 | 34 | -1 |
| Exit | 0 | 0 | – |

The HPM cycle count increases by 205640 (approximately 22.54%).
The measured changes in partition events sum to the same increase.

##### Additional variant: Forward

| Metric | T4 | T5 | Difference |
|---|---:|---:|---:|
| Cycles | 932478 | 1145968 | 213490 |
| Instret | 630122 | 630122 | 0 |
| CPI | 1.480 | 1.819 | 0.339 |
| HPM cycles | 932500 | 1145992 | 213492 |
| HPM instret | 630138 | 630138 | 0 |
| hpm1 | 92174 | 92174 | 0 |
| hpm2 | 83410 | 83410 | 0 |
| hpm3 | 0 | 0 | 0 |
| hpm4 | 43334 | 43334 | 0 |
| hpm5 | 166820 | 166820 | 0 |
| hpm6 | 0 | 83410 | 83410 |
| hpm7 | 0 | 130082 | 130082 |
| hpm8 | 34 | 34 | 0 |
| Exit | 0 | 0 | – |

The Forward HPM cycle increase is 213492, equal to the observed increases
in hpm6 and hpm7 combined.

##### Evidence

- `build/bench/t4.csv`
- `build/bench/t5.csv`
- `build/logs/personal/questions/t5-q1-t4.csv`
- `build/logs/personal/questions/t5-q1-t5.csv`

#### Q2 — RAM Wait States

Original file: [51ae267 — original prediction/plan](https://github.com/roywatermelon11370/ca2026-mycpu/blob/51ae2676209c9400e0cb2118dd7aeebe89170563/notes/t5-q2.md). Measurement source: `notes/t5-q2-results.md`.

**Reproduction commands** from the committed plan; the CSV and FST are the saved measurement evidence:
```bash
make -C 5-soc bench-one VARIANT=Forward ARCH=rv32im_zicsr RAM_WAIT=3 \
  BENCH_OUT="$(pwd)/build/logs/personal/questions/t5-q2.csv"
make -C 5-soc sim VARIANT=Forward RAM_WAIT=3 \
  ELF=../build/sw/mycpu/rv32im_zicsr/dhrystone.elf \
  SIM_ARGS="+trace=$(pwd)/build/logs/personal/questions/t5-q2.fst +trace-start=100000"
```

##### Configuration

- Benchmark: `dhrystone` (standard 500-iteration build)
- Architecture: RV32IM_Zicsr
- Pipeline: Forward
- Baseline RAM_WAIT: 0
- Assigned RAM_WAIT: 3
- Predicted HPM CPI: 6.173

The baseline is from `build/bench/t5.csv`. The new measurement
is the `Forward+w3` Dhrystone row of
`build/logs/personal/questions/t5-q2.csv`. The reported exit code
is 0.

##### Measurement and Prediction Comparison

| Metric | Baseline (w=0) | Prediction (w=3) | Measured (w=3) | Measured increase |
|---|---:|---:|---:|---:|
| hpm_cycles | 481599 | 1500231 | 1169700 | +688101 |
| hpm_instret | 243041 | 243041 | 243041 | 0 |
| hpm1: Divider busy | 0 | 0 | 0 | 0 |
| hpm2: Taken branch or jump | 43509 | 43509 | 43509 | 0 |
| hpm3: Trap taken | 0 | 0 | 0 | 0 |
| hpm4: Load-use stall | 11500 | 11500 | 11500 | 0 |
| hpm5: Flush bubble | 87018 | 87018 | 87018 | 0 |
| hpm6: I-side wait | 43509 | 772632 | 442129 | +398620 |
| hpm7: D-side wait | 96503 | 386012 | 386012 | +289509 |
| hpm8: Other | 28 | 28 | 0 | -28 |
| HPM CPI | 1.982 | 6.173 | 4.813 | +2.831 |

The measured HPM partition identity is:

$$
1169700-243041=11500+87018+442129+386012=926659.
$$

The total increase in HPM cycles is exactly the sum of the changed
partition events:

$$
688101=398620+289509-28.
$$

The separately measured SimCtrl region contains 243020 retired
instructions and 1169596 cycles with RAM_WAIT=3. Its CPI is also
4.813 when rounded to three decimal places. The HPM region is used
for the event-by-event comparison above.

##### Explanation

- Events 1, 2 and 3 do not change. The benchmark runs the same
  architectural instruction sequence, with the same number of
  taken branches/jumps and no traps or divider-busy cycles.
- The measured load-use and flush counts (events 4 and 5) remain
  unchanged in this experiment.
- D-side wait (event 7) increases by exactly 289509 cycles, or
  three times the baseline count of 96503. The measured value
  (386012) matches the prediction exactly, consistent with three
  extra wait states per RAM data access.
- I-side wait (event 6) increases by 398620 cycles, not by the
  predicted 729123. The additive prediction assumed that all
  extra fetch-wait cycles would become new non-retirement cycles.
  In the actual SoC, instruction and data transfers use separate
  RAM ports, and fetch waiting can overlap data-side waiting and
  other pipeline activity. The HPM classifier counts a cycle
  under only one partition event, with D-side wait taking
  priority over I-side wait. Fetch timing can also change which
  speculative requests are issued. These effects explain why
  the additive model overestimates the exposed instruction
  waiting cost; the aggregate counters do not isolate their
  separate contributions.
- Other cycles (event 8) fall from 28 to zero. A plausible reason
  is that those cycles now overlap higher-priority wait events;
  the aggregate counters alone cannot determine the original
  classification of each individual cycle.

The predicted cycle count exceeds the measurement by 330531 cycles.
The prediction error is entirely accounted for by 330503 fewer
I-side wait cycles and 28 fewer other cycles than predicted.
The measured CPI is 4.813, rather than the simplified additive
estimate of 6.173.

##### Waveform Evidence

![RAM_WAIT=3: instruction fetch and data load](https://raw.githubusercontent.com/roywatermelon11370/ca2026-mycpu/main/notes/screenshots/t5-q2/01-ram-wait3-fetch-and-load.png)

*RAM_WAIT=3: instruction fetch and data load*

Waveform: `build/logs/personal/questions/t5-q2.fst`.
The supplied GTKWave screenshot shows the RAM module from
210468 ps to 210490 ps. The simulation clock period is 2 ps.

The table records the displayed VALID/READY-high intervals for
one complete transaction on each RAM port. Using the same phase
of each handshake window gives an AR-to-R time difference of
8 ps, or four clock cycles.

| Transaction | AR address | AR handshake window | R handshake window | R data | Latency |
|---|---|---|---|---|---:|
| Data load | `0x8000257C` | 210473–210475 ps | 210481–210483 ps | `0x4E4F5453` | 4 cycles |
| Instruction fetch | `0x80000B24` | 210475–210477 ps | 210483–210485 ps | `0x00178793` | 4 cycles |

The instruction fetched at `0x80000B24` is confirmed by
`build/sw/mycpu/rv32im_zicsr/dhrystone.dis`:

```asm
80000b24: 00178793    addi a5,a5,1
```

Both measured transfers show the expected one-cycle RAM response
latency plus three additional wait states. On the instruction port,
an AR handshake for the next address can coincide with the R
handshake for the previous address; matching the corresponding
addresses and responses is therefore necessary.

##### Conclusion

RAM_WAIT=3 increases the measured HPM CPI from 1.982 to 4.813
without changing the retired instruction count. The waveform
confirms the four-cycle response latency on both RAM ports.
The data-wait prediction matches precisely, while the simplified
non-overlapping instruction-wait model overestimates the overall
CPI.

#### Q3 — Device Access

Original file: [f26de98 — original prediction/plan](https://github.com/roywatermelon11370/ca2026-mycpu/blob/f26de98fa7d830c7059ce6d3ed5aac080b6776b9/notes/t5-q3.md). Measurement source: `notes/t5-q3-results.md`.

**Reproduction commands** from the committed plan:
```bash
make -C software vga-ram-stores ARCH=rv32im_zicsr
make -C 5-soc sim VARIANT=Forward RAM_WAIT=0 \
  ELF=../build/sw/mycpu/rv32im_zicsr/vga-ram-stores.elf \
  SIM_ARGS="+retire-log=$(pwd)/build/logs/personal/questions/t5-q3-retire.log +trace=$(pwd)/build/logs/personal/questions/t5-q3.fst"
```

##### Configuration

- Program: `vga-ram-stores`
- Architecture: RV32IM_Zicsr
- Pipeline: Forward
- RAM_WAIT: 0
- Stores per loop: 40 (10 iterations, four stores per iteration)
- Value: `0x00123456`
- RAM address: `0x80001CE4` (`ram_cell`, from the disassembly)
- Device address: `0x20000044` (VGA palette entry 1)

##### Measured Retirement Results

The inclusive measured interval starts with the first loop NOP
and ends with the tenth loop branch. All four store instructions
retire ten times in each loop.

| Metric | RAM predicted | RAM measured | VGA predicted | VGA measured |
|---|---:|---:|---:|---:|
| Retired loop instructions | 80 | 80 | 80 | 80 |
| Stores | 40 | 40 | 40 | 40 |
| Idle cycles immediately before each store retirement | 1 | 1 | 2 | 2 |
| Cycles per consecutive store | 2 | 2 | 3 | 3 |
| Total store wait cycles | 40 | 40 | 80 | 80 |
| Taken branches | 9 | 9 | 9 | 9 |
| Idle cycles after each taken branch | 3 | 3 | 3 | 3 |
| Total taken-branch gaps | 27 | 27 | 27 | 27 |
| Loop cycles | 147 | 147 | 187 | 187 |
| Loop CPI | 1.8375 | 1.8375 | 2.3375 | 2.3375 |
| Loop cycles per store, including overhead | 3.675 | 3.675 | 4.675 | 4.675 |

Whole-program result:

```text
end cycles=440 instret=212 exit=0
```

The readback after the loops confirms that both RAM and VGA
contain the expected value:

```text
pc=800000a0 ... mem=r:20000044:4:00123456
pc=800000ac ... mem=r:80001ce4:4:00123456
```

The retirement gaps support the predicted D-side wait costs.
They are not direct samples of an HPM event counter.

##### First-Iteration Evidence

Cycle indices are zero-based and reconstructed from the
retirement records and `idle n` lines.

| Instruction | RAM PC | Retire cycle | VGA PC | Retire cycle |
|---|---|---:|---|---:|
| nop | 0x80000054 | 72 | 0x80000080 | 222 |
| sw 1 | 0x80000058 | 74 | 0x80000084 | 225 |
| sw 2 | 0x8000005C | 76 | 0x80000088 | 228 |
| sw 3 | 0x80000060 | 78 | 0x8000008C | 231 |
| sw 4 | 0x80000064 | 80 | 0x80000090 | 234 |
| addi | 0x80000068 | 81 | 0x80000094 | 235 |
| nop | 0x8000006C | 82 | 0x80000098 | 236 |
| bnez | 0x80000070 | 83 | 0x8000009C | 237 |

All consecutive RAM stores retire two cycles apart. All
consecutive VGA stores retire three cycles apart. The loop
difference is exactly 40 cycles for 40 stores.

##### Explanation

At RAM_WAIT=0, the RAM accepts AW and W and returns B one
cycle later. The store occupies two cycles including its
request cycle.

The VGA is connected through MemPortSlave. AW and W are
buffered in the first cycle, the combined MemPort write updates
the VGA palette in the second cycle, and the wrapper returns
B in the third cycle. Thus, VGA uses one additional cycle
for every store compared with RAM. The crossbar selects
and routes the transaction combinationally and does not
introduce an additional registered cycle.

Both whole-loop measurements match the predictions:

$$
C_{\mathrm{RAM}}=80+40+27=147
$$

$$
C_{\mathrm{VGA}}=80+80+27=187
$$

##### Waveform Verification

![RAM store — slave 7](https://raw.githubusercontent.com/roywatermelon11370/ca2026-mycpu/main/notes/screenshots/t5-q3/01-ram-store-slave7.png)

*RAM store — slave 7*

![VGA store — slave 4](https://raw.githubusercontent.com/roywatermelon11370/ca2026-mycpu/main/notes/screenshots/t5-q3/02-vga-store-slave4.png)

*VGA store — slave 4*

The waveform was successfully generated at
`build/logs/personal/questions/t5-q3.fst`.

The supplied GTKWave screenshots show the RAM data port
(crossbar slave 7) and VGA palette device (crossbar slave 4).
The clock period is 2 ps. The following times are read from
the displayed waveform intervals; using the same phase in
both handshake windows gives the response latency.

| Transaction | AW/W transfer window | B transfer window | Difference | Latency |
|---|---|---|---:|---:|
| RAM store | 3857–3859 ps | 3859–3861 ps | 2 ps | 1 cycle |
| VGA store | 4157–4159 ps | 4161–4163 ps | 4 ps | 2 cycles |

For the VGA store, the slave-side VALID and READY signals
are observed as follows:

| Signal | C0 (4157–4159 ps) | C1 (4159–4161 ps) | C2 (4161–4163 ps) |
|---|---:|---:|---:|
| AWVALID | 1 | 0 | 0 |
| AWREADY | 1 | 0 | 1 |
| WVALID | 1 | 0 | 0 |
| WREADY | 1 | 0 | 1 |
| BVALID | 0 | 0 | 1 |
| BREADY | 0 | 1 | 1 |
| Event | AW/W transfers | Buffered write reaches VGA | B transfer |

The RAM screenshot shows AW address `0x80001CE4`; the VGA
waveform is identified by slave 4 and its address is confirmed
by the retire log (`0x20000044`). The actual device-side
MemPort request is not displayed in the screenshot, so the
intermediate write step is explained from the wrapper's source
code rather than directly measured.

The measured slave-side AXI timing matches the prediction.
RAM has one cycle of AW/W-to-B latency and VGA has two.
Consequently all 40 VGA stores add 40 cycles relative to RAM.

##### Evidence Files

- `build/logs/personal/questions/t5-q3-retire.log`
- `build/logs/personal/questions/t5-q3.fst`
- `build/sw/mycpu/rv32im_zicsr/vga-ram-stores.dis`

## Conclusion

The recorded measurements illustrate the effects of UART polling, memory bounds, iterative division, timer interrupts, pipeline hazards, CSR serialization and AXI4-Lite bus transactions across the five implementations. All data fields directly comparable with the reference benchmark tables agree.



