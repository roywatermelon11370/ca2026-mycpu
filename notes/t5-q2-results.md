# T5 Q2: Experimental Results — RAM Wait States

## Configuration

- Benchmark: `dhrystone` (standard 500-iteration build)
- Architecture: RV32IM_Zicsr
- Pipeline: Forward
- Baseline RAM_WAIT: 0
- Assigned RAM_WAIT: 3
- Predicted HPM CPI: 6.173

The baseline is from `build/bench/t5.csv`. The new measurement
is the `Forward+w3` Dhrystone row of
`build/logs/personal/questions/t5-q2.csv`. The reported exit code
is 0.

## Measurement and Prediction Comparison

| Metric | Baseline (w=0) | Prediction (w=3) | Measured (w=3) | Measured increase |
|---|---:|---:|---:|---:|
| hpm_cycles | 481599 | 1500231 | 1169700 | +688101 |
| hpm_instret | 243041 | 243041 | 243041 | 0 |
| hpm1: Divider busy | 0 | 0 | 0 | 0 |
| hpm2: Taken branch or jump | 43509 | 43509 | 43509 | 0 |
| hpm3: Trap taken | 0 | 0 | 0 | 0 |
| hpm4: Load-use stall | 11500 | 11500 | 11500 | 0 |
| hpm5: Flush bubble | 87018 | 87018 | 87018 | 0 |
| hpm6: I-side wait | 43509 | 772632 | 442129 | +398620 |
| hpm7: D-side wait | 96503 | 386012 | 386012 | +289509 |
| hpm8: Other | 28 | 28 | 0 | -28 |
| HPM CPI | 1.982 | 6.173 | 4.813 | +2.831 |

The measured HPM partition identity is:

$$
1169700-243041=11500+87018+442129+386012=926659.
$$

The total increase in HPM cycles is exactly the sum of the changed
partition events:

$$
688101=398620+289509-28.
$$

The separately measured SimCtrl region contains 243020 retired
instructions and 1169596 cycles with RAM_WAIT=3. Its CPI is also
4.813 when rounded to three decimal places. The HPM region is used
for the event-by-event comparison above.

## Explanation

- Events 1, 2 and 3 do not change. The benchmark runs the same
  architectural instruction sequence, with the same number of
  taken branches/jumps and no traps or divider-busy cycles.
- The measured load-use and flush counts (events 4 and 5) remain
  unchanged in this experiment.
- D-side wait (event 7) increases by exactly 289509 cycles, or
  three times the baseline count of 96503. The measured value
  (386012) matches the prediction exactly, consistent with three
  extra wait states per RAM data access.
- I-side wait (event 6) increases by 398620 cycles, not by the
  predicted 729123. The additive prediction assumed that all
  extra fetch-wait cycles would become new non-retirement cycles.
  In the actual SoC, instruction and data transfers use separate
  RAM ports, and fetch waiting can overlap data-side waiting and
  other pipeline activity. The HPM classifier counts a cycle
  under only one partition event, with D-side wait taking
  priority over I-side wait. Fetch timing can also change which
  speculative requests are issued. These effects explain why
  the additive model overestimates the exposed instruction
  waiting cost; the aggregate counters do not isolate their
  separate contributions.
- Other cycles (event 8) fall from 28 to zero. A plausible reason
  is that those cycles now overlap higher-priority wait events;
  the aggregate counters alone cannot determine the original
  classification of each individual cycle.

The predicted cycle count exceeds the measurement by 330531 cycles.
The prediction error is entirely accounted for by 330503 fewer
I-side wait cycles and 28 fewer other cycles than predicted.
The measured CPI is 4.813, rather than the simplified additive
estimate of 6.173.

## Waveform Evidence

Waveform: `build/logs/personal/questions/t5-q2.fst`.
The supplied GTKWave screenshot shows the RAM module from
210468 ps to 210490 ps. The simulation clock period is 2 ps.

The table records the displayed VALID/READY-high intervals for
one complete transaction on each RAM port. Using the same phase
of each handshake window gives an AR-to-R time difference of
8 ps, or four clock cycles.

| Transaction | AR address | AR handshake window | R handshake window | R data | Latency |
|---|---|---|---|---|---:|
| Data load | `0x8000257C` | 210473–210475 ps | 210481–210483 ps | `0x4E4F5453` | 4 cycles |
| Instruction fetch | `0x80000B24` | 210475–210477 ps | 210483–210485 ps | `0x00178793` | 4 cycles |

The instruction fetched at `0x80000B24` is confirmed by
`build/sw/mycpu/rv32im_zicsr/dhrystone.dis`:

```asm
80000b24: 00178793    addi a5,a5,1
```

Both measured transfers show the expected one-cycle RAM response
latency plus three additional wait states. On the instruction port,
an AR handshake for the next address can coincide with the R
handshake for the previous address; matching the corresponding
addresses and responses is therefore necessary.

## Conclusion

RAM_WAIT=3 increases the measured HPM CPI from 1.982 to 4.813
without changing the retired instruction count. The waveform
confirms the four-cycle response latency on both RAM ports.
The data-wait prediction matches precisely, while the simplified
non-overlapping instruction-wait model overestimates the overall
CPI.
