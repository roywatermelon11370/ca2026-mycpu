## Experimental Results (T4 Q2)

### Configuration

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

### Disassembly and memory addresses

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

### Measured results (from the retire logs)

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

### Retire-log excerpt and cycle positions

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

### Waveform evidence

| Variant | Load-use stall interval (simulation time) | Clock cycles |
|---|---|---:|
| Stall | 3813–3817 ps | 2 |
| Forward | 3785–3787 ps | 1 |
| EarlyBranch | 3777–3779 ps | 1 |

The waveforms show the dependent load at `0x8000006C` held in ID while
the producer at `0x80000068` progresses through the pipeline. Each
simulation clock cycle spans 2 ps in the trace.

**Figure: Stall — dependent load in ID for two extra cycles.**

<!-- Upload image(20261226-062029).webp here in HackMD. -->

**Figure: Forward — dependent load in ID for one extra cycle.**

<!-- Upload image(20261226-062618).webp here in HackMD. -->

**Figure: EarlyBranch — dependent load in ID for one extra cycle.**

<!-- Upload image(20261226-063206).webp here in HackMD. -->

### Evidence files

- `build/logs/personal/questions/t4-q2-Stall-retire.log`
- `build/logs/personal/questions/t4-q2-Forward-retire.log`
- `build/logs/personal/questions/t4-q2-EarlyBranch-retire.log`
- `build/logs/personal/questions/t4-q2-Stall.fst`
- `build/logs/personal/questions/t4-q2-Forward.fst`
- `build/logs/personal/questions/t4-q2-EarlyBranch.fst`
- `build/sw/mycpu/rv32im_zicsr/hazard-load-load.dis`

