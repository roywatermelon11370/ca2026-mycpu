## Experimental Results (T3 Q1)

### Configuration and command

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

### Simulator output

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

### Interrupt records and cycle positions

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

### Interrupted division and restart measurements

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

### Whole-run cycle accounting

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

### Evidence

- `build/logs/personal/questions/t3-q1.log`
- `build/logs/personal/questions/t3-q1-retire.log`
- `build/sw/mycpu/rv32im_zicsr/irqtrap-div.dis`

