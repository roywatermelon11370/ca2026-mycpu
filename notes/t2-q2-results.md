## Experimental Results (T2 Q2)

### Configuration and commands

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

### Measurements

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

### Retire-log instruction count

| Hardware division/remainder instruction | RV32I | RV32IM |
|---|---:|---:|
| DIV | 0 | 0 |
| DIVU | 0 | 21 |
| REM | 0 | 0 |
| REMU | 0 | 21 |
| Total | 0 | 42 |

The RV32IM retire log contains 1428 idle cycles; both retire logs are
available for an operand-by-operand comparison with the libgcc routines.

### Evidence

- `build/logs/personal/questions/t2-q2-rv32i.log`
- `build/logs/personal/questions/t2-q2-rv32im.log`
- `build/logs/personal/questions/t2-q2-rv32i-retire.log`
- `build/logs/personal/questions/t2-q2-rv32im-retire.log`

