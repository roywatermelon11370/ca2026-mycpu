## Experimental Results (T4 Q1)

### Configuration and command

- Assigned variant: `EarlyBranch`
- `I_WAIT=4`, `D_WAIT=1`
- Architecture: RV32IM_Zicsr

```bash
make -C 4-pipeline bench-one I_WAIT=4 D_WAIT=1 VARIANT=EarlyBranch \
    BENCH_OUT="$(pwd)/build/logs/personal/questions/t4-q1.csv"
```

### Dhrystone measurements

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

### Other benchmark rows from the assigned run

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

### Evidence

- `build/bench/t4.csv`
- `build/logs/personal/questions/t4-q1.log`
- `build/logs/personal/questions/t4-q1.csv`

