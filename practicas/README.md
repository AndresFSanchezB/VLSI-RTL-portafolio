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
| `apb_timer` | Countdown timer with an APB register interface (load, control, status); self-checking testbench | Behavioral |
| `apb_uart_interface` | APB register bridge to a UART stub that loops the written byte back (no serial line) | Behavioral |
| `timer_ip_lab` | Loadable countdown timer with a done flag, parameterized width | Behavioral |
| `soc_debug_lab` | 4-bit ALU connected to a UART stub, with an intentional width mismatch to find with lint and waveforms | Structural |

### Clocks, resets and clock-domain crossing

| Folder | What it shows |
| --- | --- |
| `metastability_lab` | A single flip-flop sampling an asynchronous input |
| `cdc_syncronizer` | Two-flop synchronizer |
| `multistage_sync` | Two-stage and three-stage synchronizers side by side |
| `sync_logic_lab` | Reset synchronizer (asynchronous assert, synchronous release) and two-flop data synchronizer under one top |
| `async_fifo_simple` | 8-entry FIFO with separate write and read clocks. First version: the pointers are binary and cross domains without synchronizers, so it is only valid as a functional simulation |
| `multiclock_lab` | Clock divider and a plain clock multiplexer (no glitch protection) |
| `clock_gating_lab` | Flip-flop with and without an AND-gated clock (no latch, so it can glitch) |
| `low_power_lab` | Counter in three versions: free-running, with enable, and with a modeled power control |
| `reset_lab` | Synchronous, asynchronous, global and per-domain resets |

RTL simulation does not model metastability; these labs show the structures and their latency.

Each folder has a `runsim.bash` (or `sim.sh`) script that compiles the testbench with Verilator (`--binary --timing --trace`), runs it and opens the waveform in GTKWave:

```bash
cd uart_receiver
./runsim.bash
```

---

### Synthesis with Yosys

- `synthesis_lab/and_gate`: commented Yosys script (read, elaborate, map to sky130, write netlist). The netlist in the folder is the generic one, before cell mapping. The Liberty path in the script is local and has to be changed.
- `4bit_upcounter/counter_synth.v` and `counter_gates.json`: generic-gate netlist of the counter, in Verilog and in JSON (the JSON can be drawn with netlistsvg).

The `mini_soc` lab (ALU, counter and mux) has its own repository: [mini_soc2](https://github.com/AndresFSanchezB/mini_soc2).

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

### `spm` equivalence check

`spm/eqy_fix.eqy` is the EQY configuration that compares the `spm` RTL with the netlist after place-and-route. The check passed: EQY proved both designs equivalent. The paths in the file are local.

### What is not in the repository

LibreLane `runs/` folders (hundreds of MB per run), Verilator `obj_dir/` builds and `.vcd` waveforms are generated files and are ignored. From each run only the final metrics and the layout image are kept.
