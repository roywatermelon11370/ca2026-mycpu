## Experimental Results (T1 Q1)

### Configuration

- Program: `strings`, RV32I, UART console (`CONSOLE_UART=1`)
- Assigned `UART_DIVIDER`: 41
- Second `UART_DIVIDER`: 64
- SimCtrl comparison value from the task README: 33,624 cycles and instructions

### Commands

```bash
make -C software strings CONSOLE_UART=1 BUILD=../build/uart
make -C 1-single-cycle sim UART_DIVIDER=41 ELF=../build/uart/sw/mycpu/rv32i/strings.elf
make -C 1-single-cycle sim UART_DIVIDER=64 ELF=../build/uart/sw/mycpu/rv32i/strings.elf
```

### Measurements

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

### Evidence

- `build/logs/personal/questions/t1-q1.log`
- `build/logs/personal/questions/t1-q1-second-64.log`

