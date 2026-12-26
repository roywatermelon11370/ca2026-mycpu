## Experimental Results (T3 Q3)

### Configuration and commands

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

### Measurements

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

### Disassembly evidence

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

### Evidence

- `build/logs/personal/questions/t3-q3.log`
- `build/logs/personal/questions/t3-q3-adjusted.log`
- `build/logs/personal/questions/t3-q3-retire.log`
- `build/logs/personal/questions/t3-q3-adjusted-retire.log`
- `build/sw/mycpu/rv32im_zicsr/perf-div-loop.dis`
- `build/sw/mycpu/rv32im_zicsr/perf-div-loop-adjusted.dis`

