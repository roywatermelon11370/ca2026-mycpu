## Experimental Results (T5 Q1)

### Configuration and evidence origin

- Assigned benchmark: `qrcode-table-L`
- Assigned variant: `EarlyBranch`
- Additional comparison variant: `Forward`
- Same architecture in each comparison: RV32IM_Zicsr

These measurements were extracted from the existing T4 and T5 baseline
benchmark CSVs, not rerun by the personal verification script.
The T5 benchmark CSV was completed on 2026-12-21, after the T5 Q1
prediction commit was pushed on 2026-12-20 (local timestamps).

### Assigned variant: EarlyBranch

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

### Additional variant: Forward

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

### Evidence

- `build/bench/t4.csv`
- `build/bench/t5.csv`
- `build/logs/personal/questions/t5-q1-t4.csv`
- `build/logs/personal/questions/t5-q1-t5.csv`

