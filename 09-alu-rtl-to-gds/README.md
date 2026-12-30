# 09 · 16-bit ALU, from RTL to GDS (sky130)

A registered 16-bit ALU taken through the open-source ASIC flow, LibreLane (formerly OpenLane 2), to a routed layout on the SkyWater sky130 process.

![Routed layout](docs/my_alu_layout.png)

## Design (`rtl/my_alu.v`)

Input registers, combinational ALU and output register: two clock cycles of latency, one result per cycle, synchronous reset.

| `op` | Operation | `op` | Operation |
|------|-----------|------|-----------|
| 000 | `a + b` | 100 | `a ^ b` |
| 001 | `a - b` | 101 | `a << b[3:0]` |
| 010 | `a & b` | 110 | `a >> b[3:0]` |
| 011 | `a \| b` | 111 | `a[7:0] * b[7:0]` |

## Verification (`tb/tb_my_alu.v`)

Self-checking testbench: 36 corner-case pairs and 2,000 random pairs for each operation, 16,289 checks with the reset check, 0 mismatches. The reference model does not use the same operators as the RTL (bitwise adder, one-bit shifts, shift-and-add multiplication). Any mismatch fails `make` and the CI build.

```
make alu16
```

## Physical implementation

Results of the run, from [`docs/metrics.json`](docs/metrics.json), with a 10 ns clock (100 MHz):

| Metric | Value |
|--------|-------|
| Die area / core area | 19,662 µm² / 15,146 µm² |
| Standard cells, without fill | 1,084 (51 flip-flops) |
| Core utilization | 62.9 % |
| Routed wire length | 26.7 mm |
| Estimated power | 1.08 mW |
| DRC (Magic, KLayout) / LVS | 0 errors / 0 errors |
| Hold slack, worst corner | +0.20 ns |

Setup slack by corner, worst of the three interconnect models:

| Corner | Setup slack | Meets 100 MHz |
|--------|-------------|---------------|
| Fast, −40 °C, 1.95 V | +5.90 ns | Yes |
| Typical, 25 °C, 1.80 V | +4.13 ns | Yes |
| Slow, 100 °C, 1.60 V | **−1.06 ns** | **No** |

**Timing is not closed in the slow corner.** The worst path misses by 1.06 ns, and that corner also has 281 maximum-slew violations. The next step is to find the critical path in the timing report and either pipeline it or relax the clock.

To run the flow again: `librelane config.json`.
