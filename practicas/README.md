# RTL practice: Verilator and LibreLane

Practice work kept apart from the main portfolio. It has two parts:

1. **Verilog with Verilator.** Small designs, each with its own testbench, simulated with Verilator and viewed in GTKWave.
2. **RTL-to-GDS with LibreLane.** Designs taken through the open-source ASIC flow (LibreLane, formerly OpenLane 2) on the SkyWater sky130 process, from synthesis to a routed layout with sign-off checks.

Everything was run on Ubuntu (WSL).

---

## 1. Verilog with Verilator

| Folder | Design | Modeling style |
| --- | --- | --- |
| `and_gate` | AND gate | Gate level |
| `half_adder` | Half adder | Gate level |
| `multiplex_4x1` | 4-to-1 multiplexer | Gate level |
| `mux4x1_dataflow` | 4-to-1 multiplexer | Dataflow |
| `mux4x1_behavioral` | 4-to-1 multiplexer | Behavioral |
| `jk_ff` | JK flip-flop with preset | Behavioral |
| `4bit_upcounter` | 4-bit synchronous up counter | Behavioral |
| `down_counter_4bit` | 4-bit synchronous down counter | Behavioral |
| `ripple_4bitcounter` | 4-bit ripple counter built from T flip-flops | Structural |
| `uart_receiver` | UART receiver; the testbench sends two bytes and checks them | Behavioral |
| `apb_timer` | Countdown timer with an APB register interface (load, control, status) | Behavioral |

Each folder has a `runsim.bash` (or `sim.sh`) script that compiles the testbench with Verilator (`--binary --timing --trace`), runs it and opens the waveform in GTKWave:

```bash
cd uart_receiver
./runsim.bash
```

---

## 2. RTL-to-GDS with LibreLane (sky130)

| Folder | Design | Cells | Die area (µm²) | Setup slack (ns) | DRC / LVS |
| --- | --- | --- | --- | --- | --- |
| `LibreLane` | `my_alu`: 16-bit registered ALU, 10 ns clock | 2,802 | 19,662 | **−1.06** (18 setup violations) | Clean |
| `and_gate_pnr` | AND gate on a fixed 60 × 60 µm die | 520 | 3,600 | +4.04 | Clean |
| `multiplex_4x1_pnr` | 4-to-1 multiplexer | 509 | 3,600 | +3.15 | Clean |
| `spm` | Serial/parallel multiplier, the LibreLane example design (Efabless, Apache 2.0) | 1,226 | 10,367 | +3.59 | Clean |

Cell counts include the filler, tap and decap cells that the flow inserts. The numbers come from each run's `final/metrics.json`, which is kept in the repository along with the rendered layout.

**`my_alu` does not meet timing at 100 MHz yet:** the worst setup path misses by 1.06 ns. The next steps are to relax the clock period or to pipeline the slowest operation.

### Layouts

| `my_alu` | `spm` |
| --- | --- |
| ![my_alu layout](LibreLane/runs/RUN_2026-11-16_16-37-07/final/render/my_alu.png) | ![spm layout](spm/runs/RUN_2026-12-14_13-02-16/final/render/spm.png) |

| `and_gate_pnr` | `multiplex_4x1_pnr` |
| --- | --- |
| ![AND gate layout](and_gate_pnr/runs/RUN_2026-12-14_15-09-06/final/render/and_gate_design.png) | ![4-to-1 mux layout](multiplex_4x1_pnr/runs/RUN_2026-12-14_16-44-51/final/render/mux4x1.png) |

### `and_gate_pnr` analysis script

`and_gate_pnr/analisis.sh` gathers the analyses of the latest run into one report: sign-off checks, the critical timing path, power, IR drop and post-layout SPICE at a chosen process corner (`tt`, `ss` or `ff`), plus an optional gate-level simulation with a testbench. The folder also has Graphviz views of the netlist at each stage (RTL, generic synthesis, sky130 synthesis and after place-and-route).

### What is not in the repository

LibreLane `runs/` folders (hundreds of MB per run), Verilator `obj_dir/` builds and `.vcd` waveforms are generated files and are ignored. From each run only the final metrics and the layout image are kept.
