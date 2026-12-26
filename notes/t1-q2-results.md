## Experimental Results (T1 Q2)

### Configuration and original run

- Program: `quicksort`, RV32I
- Assigned `RAM_BYTES`: 1048576 (1 MiB)
- Original software linker RAM length: 4 MiB

```bash
make -C software quicksort ARCH=rv32i
make -C 1-single-cycle sim RAM_BYTES=1048576 \
    ELF=../build/sw/mycpu/rv32i/quicksort.elf \
    SIM_ARGS="+retire-log=$(pwd)/build/logs/personal/questions/t1-q2-retire.log"
```

| Metric | Observed result |
|---|---|
| Simulator halt cause | 5 (`bad-address`) |
| Faulting PC | `0x80000194` |
| Cycles | 820 |
| Instret | 819 |
| Simulator exit code | 69 |
| Make exit code | 2 |

Simulator output:

```text
sim: halted: cause=5 (bad-address) pc=0x80000194 cycles=820 instret=819
make: *** [../sim/task.mk:184: sim] Error 69
```

Final retire-log records:

```text
pc=80000190 inst=fe010113 next=80000194 rd=2 val=803fffe0 mem=- csr=- trap=- halt=0 mip=-
pc=80000194 inst=00912a23 next=80000194 rd=0 val=00000000 mem=- csr=- trap=- halt=5 mip=-
idle 1
end cycles=820 instret=819 halt=5
```

The final instruction is `sw s1, 20(sp)` and its effective address is
`0x803FFFE0 + 20 = 0x803FFFF4`, outside the assigned physical RAM range.

### Corrected software build

An independent linker script was prepared at `build/t1-q2-fixed/link.ld`
and its RAM length was changed from `4M` to `1M`. The original
`software/runtime/link.ld` remains at `4M`.

The generated `quicksort.map` verifies the new configuration:

| Symbol or region | Original | Corrected build |
|---|---|---|
| RAM origin | `0x80000000` | `0x80000000` |
| Linker RAM length | `0x00400000` | `0x00100000` |
| `__stack_top` | `0x80400000` | `0x80100000` |
| `__heap_end` | `0x803F0000` | `0x800F0000` |

The corrected ELF was successfully built at:
`build/t1-q2-fixed/sw/mycpu/rv32i/quicksort.elf`.

**Follow-up simulation:** no saved output for the corrected execution was
found. The corrected ELF and map are verified, but the new simulator
exit status and cycle/instruction counts still need saved evidence.

### Evidence

- `build/logs/personal/questions/t1-q2.log`
- `build/logs/personal/questions/t1-q2-retire.log`
- `build/t1-q2-fixed/sw/mycpu/rv32i/quicksort.map`

