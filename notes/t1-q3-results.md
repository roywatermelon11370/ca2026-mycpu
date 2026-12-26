## Experimental Results (T1 Q3)

### Configuration and commands

- Program: Dhrystone, RV32I
- Assigned loop counts: 1900 and 200

```bash
make -C software dhrystone LOOPS=1900 BUILD=../build/loops1900
make -C 1-single-cycle sim ELF=../build/loops1900/sw/mycpu/rv32i/dhrystone.elf \
    SIM_ARGS="+retire-log=$(pwd)/build/logs/personal/questions/t1-q3-retire.log"
make -C software dhrystone LOOPS=200 BUILD=../build/loops200
make -C 1-single-cycle sim ELF=../build/loops200/sw/mycpu/rv32i/dhrystone.elf
```

### Measurements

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

### Evidence

- `build/logs/personal/questions/t1-q3-1900.log`
- `build/logs/personal/questions/t1-q3-200.log`
- `build/logs/personal/questions/t1-q3-retire.log`

