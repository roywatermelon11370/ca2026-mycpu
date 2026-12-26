## Experimental Results (T3 Q2)

### Configuration and commands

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

### irqtrap measurements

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

### perf measurements (TICK_DIVISOR=38)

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

### Co-simulation

All 16 programs agree with the golden model: `quicksort`, `sb`, `strings`,
`muldiv`, `qrcode`, `dhrystone`, `duremark`, `ecall`, `perf`, `irqtrap`,
`quiz-arith`, `quiz-sine`, `quiz-nn`, `quiz-enc`, `fibonacci`, and `jit`.
The `jit` program's matching exit code is 42; the other 15 exit with 0.

### Evidence

- `build/logs/personal/questions/t3-q2-default.log`
- `build/logs/personal/questions/t3-q2-irqtrap.log`
- `build/logs/personal/questions/t3-q2-perf.log`
- `build/logs/personal/questions/t3-q2-cosim.log`

