# T5 Q3: Experimental Results — Device Access

## Configuration

- Program: `vga-ram-stores`
- Architecture: RV32IM_Zicsr
- Pipeline: Forward
- RAM_WAIT: 0
- Stores per loop: 40 (10 iterations, four stores per iteration)
- Value: `0x00123456`
- RAM address: `0x80001CE4` (`ram_cell`, from the disassembly)
- Device address: `0x20000044` (VGA palette entry 1)

## Measured Retirement Results

The inclusive measured interval starts with the first loop NOP
and ends with the tenth loop branch. All four store instructions
retire ten times in each loop.

| Metric | RAM predicted | RAM measured | VGA predicted | VGA measured |
|---|---:|---:|---:|---:|
| Retired loop instructions | 80 | 80 | 80 | 80 |
| Stores | 40 | 40 | 40 | 40 |
| Idle cycles immediately before each store retirement | 1 | 1 | 2 | 2 |
| Cycles per consecutive store | 2 | 2 | 3 | 3 |
| Total store wait cycles | 40 | 40 | 80 | 80 |
| Taken branches | 9 | 9 | 9 | 9 |
| Idle cycles after each taken branch | 3 | 3 | 3 | 3 |
| Total taken-branch gaps | 27 | 27 | 27 | 27 |
| Loop cycles | 147 | 147 | 187 | 187 |
| Loop CPI | 1.8375 | 1.8375 | 2.3375 | 2.3375 |
| Loop cycles per store, including overhead | 3.675 | 3.675 | 4.675 | 4.675 |

Whole-program result:

```text
end cycles=440 instret=212 exit=0
```

The readback after the loops confirms that both RAM and VGA
contain the expected value:

```text
pc=800000a0 ... mem=r:20000044:4:00123456
pc=800000ac ... mem=r:80001ce4:4:00123456
```

The retirement gaps support the predicted D-side wait costs.
They are not direct samples of an HPM event counter.

## First-Iteration Evidence

Cycle indices are zero-based and reconstructed from the
retirement records and `idle n` lines.

| Instruction | RAM PC | Retire cycle | VGA PC | Retire cycle |
|---|---|---:|---|---:|
| nop | 0x80000054 | 72 | 0x80000080 | 222 |
| sw 1 | 0x80000058 | 74 | 0x80000084 | 225 |
| sw 2 | 0x8000005C | 76 | 0x80000088 | 228 |
| sw 3 | 0x80000060 | 78 | 0x8000008C | 231 |
| sw 4 | 0x80000064 | 80 | 0x80000090 | 234 |
| addi | 0x80000068 | 81 | 0x80000094 | 235 |
| nop | 0x8000006C | 82 | 0x80000098 | 236 |
| bnez | 0x80000070 | 83 | 0x8000009C | 237 |

All consecutive RAM stores retire two cycles apart. All
consecutive VGA stores retire three cycles apart. The loop
difference is exactly 40 cycles for 40 stores.

## Explanation

At RAM_WAIT=0, the RAM accepts AW and W and returns B one
cycle later. The store occupies two cycles including its
request cycle.

The VGA is connected through MemPortSlave. AW and W are
buffered in the first cycle, the combined MemPort write updates
the VGA palette in the second cycle, and the wrapper returns
B in the third cycle. Thus, VGA uses one additional cycle
for every store compared with RAM. The crossbar selects
and routes the transaction combinationally and does not
introduce an additional registered cycle.

Both whole-loop measurements match the predictions:

$$
C_{\mathrm{RAM}}=80+40+27=147
$$

$$
C_{\mathrm{VGA}}=80+80+27=187
$$

## Waveform Verification

The waveform was successfully generated at
`build/logs/personal/questions/t5-q3.fst`.

The supplied GTKWave screenshots show the RAM data port
(crossbar slave 7) and VGA palette device (crossbar slave 4).
The clock period is 2 ps. The following times are read from
the displayed waveform intervals; using the same phase in
both handshake windows gives the response latency.

| Transaction | AW/W transfer window | B transfer window | Difference | Latency |
|---|---|---|---:|---:|
| RAM store | 3857–3859 ps | 3859–3861 ps | 2 ps | 1 cycle |
| VGA store | 4157–4159 ps | 4161–4163 ps | 4 ps | 2 cycles |

For the VGA store, the slave-side VALID and READY signals
are observed as follows:

| Signal | C0 (4157–4159 ps) | C1 (4159–4161 ps) | C2 (4161–4163 ps) |
|---|---:|---:|---:|
| AWVALID | 1 | 0 | 0 |
| AWREADY | 1 | 0 | 1 |
| WVALID | 1 | 0 | 0 |
| WREADY | 1 | 0 | 1 |
| BVALID | 0 | 0 | 1 |
| BREADY | 0 | 1 | 1 |
| Event | AW/W transfers | Buffered write reaches VGA | B transfer |

The RAM screenshot shows AW address `0x80001CE4`; the VGA
waveform is identified by slave 4 and its address is confirmed
by the retire log (`0x20000044`). The actual device-side
MemPort request is not displayed in the screenshot, so the
intermediate write step is explained from the wrapper's source
code rather than directly measured.

The measured slave-side AXI timing matches the prediction.
RAM has one cycle of AW/W-to-B latency and VGA has two.
Consequently all 40 VGA stores add 40 cycles relative to RAM.

## Evidence Files

- `build/logs/personal/questions/t5-q3-retire.log`
- `build/logs/personal/questions/t5-q3.fst`
- `build/sw/mycpu/rv32im_zicsr/vga-ram-stores.dis`
