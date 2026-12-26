## Experimental Results (T2 Q1)

### Configuration and commands

- Program: `qrcode`, RV32IM
- Assigned QR text: `MYCPU P76151571 956`
- Divider latencies: 34 and 66 cycles

```bash
make -C software qrcode ARCH=rv32im QR_TEXT="MYCPU P76151571 956" BUILD=../build/t2-q1
make -C 2-rv32im sim DIV_LATENCY=34 ELF=../build/t2-q1/sw/mycpu/rv32im/qrcode.elf \
    SIM_ARGS="+retire-log=$(pwd)/build/logs/personal/questions/t2-q1-retire.log"
make -C 2-rv32im sim DIV_LATENCY=66 ELF=../build/t2-q1/sw/mycpu/rv32im/qrcode.elf
```

### Whole-program measurements

| Divider latency | Cycles | Instret | Cycles − instret |
|---|---:|---:|---:|
| 34 | 2323774 | 2059662 | 264112 |
| 66 | 2572350 | 2059662 | 512688 |
| Difference | 248576 | 0 | 248576 |

### Per-ECC benchmark region

| ECC | Cycles (34) | Cycles (66) | Instret (both) |
|---|---:|---:|---:|
| L | 511198 | 565982 | 452981 |
| M | 517465 | 572153 | 459350 |
| Q | 521316 | 575940 | 463269 |
| H | 707011 | 788419 | 620506 |

### Retire-log instruction count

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

### Evidence

- `build/logs/personal/questions/t2-q1-34.log`
- `build/logs/personal/questions/t2-q1-66.log`
- `build/logs/personal/questions/t2-q1-retire.log`

