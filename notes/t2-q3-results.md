## Experimental Results (T2 Q3)

### Configuration and selected instruction

- Program: `qrcode`, RV32IM
- Divider latency: `DIV_LATENCY=34`
- Trace start: `8620`
- Selected instruction: the second division in the T2 Q1 retire log
- PC: `0x80000DA4`
- Instruction: `div s11, s11, a7`
- Dividend: `0x00000022` (34)
- Divisor: `0x00000001` (1)

Command (from the repository root):

```bash
make -C 2-rv32im sim \
    DIV_LATENCY=34 \
    ELF=../build/t2-q1/sw/mycpu/rv32im/qrcode.elf \
    SIM_ARGS="+trace=../build/logs/personal/questions/t2-q3.fst +trace-start=8620"
```

The simulator completed with `cycles=2323774 instret=2059662`.
The corresponding Q1 retire record is:

```text
idle 34
pc=80000da4 inst=031dcdb3 next=80000da8 rd=27 val=00000022 mem=- csr=- trap=- halt=0 mip=-
```

### Request and response

| Signal | Request | Response |
|---|---:|---:|
| Cycle (zero-based) | 8626 | 8660 |
| GTKWave marker (same clock phase) | 25514 ps | 25582 ps |
| `io_req_valid` | 1 | 1 |
| `io_req_ready` | 1 | 0 |
| `io_resp_valid` | 0 | 1 |
| `io_busy` | 0 | 1 |
| `state` | `00` (Idle) | `11` (Finish) |
| `pc` | `0x80000DA4` | `0x80000DA4` |
| `io_wen` | 0 | 1 |

The request screenshot has a marker at 25513 ps (the request signals are
also high during the following low phase at 25514 ps). The response
screenshot has a marker at 25582 ps. Compare the same clock phase:

$$
\frac{25582-25514}{2}=34\ \text{cycles}
$$

The `ps` labels are simulation timestamps, not a measured physical clock frequency.

**Figure: Request (25513 ps).**

<!-- Upload image(20261225-173653).webp here in HackMD. -->

**Figure: Response (25582 ps).**

<!-- Upload image(20261225-173721).webp here in HackMD. -->

### PC and register write enable

| Cycle (inclusive) | PC | `io_wen` |
|---|---|---:|
| 8626–8659 | `0x80000DA4` | 0 |
| 8660 (response) | `0x80000DA4` | 1 |

The instruction advances to `0x80000DA8` after the response and writes
`0x00000022` to `s11` (x27), as recorded in the retire log.

### Divider register measurements

| Observation | Cycle (zero-based) | GTKWave marker | `count` | `quotient` | `remainder` |
|---|---:|---:|---:|---|---|
| After setup | 8628 | 25518 ps | 0 | `0x00000022` | `0x00000000` |
| After iteration 1 | 8629 | 25520 ps | 1 | `0x00000044` | `0x00000000` |
| After iteration 2 | 8630 | 25522 ps | 2 | `0x00000088` | `0x00000000` |
| After iteration 32 (response) | 8660 | 25582 ps | 0 (wraparound) | `0x00000022` | `0x00000000` |

**Figure: Setup completed (25518 ps).**

<!-- Upload image(20261225-173543).webp here in HackMD. -->

**Figure: Iteration 1 completed (25520 ps).**

<!-- Upload image(20261225-173553).webp here in HackMD. -->

**Figure: Iteration 2 completed (25522 ps).**

<!-- Upload image(20261225-173602).webp here in HackMD. -->

### Evidence files

- `build/logs/personal/questions/t2-q1-retire.log`
- `build/logs/personal/questions/t2-q3.log`
- `build/logs/personal/questions/t2-q3.fst`

<!-- Complete your own hand calculation and analysis of the completes signal in the report. -->
