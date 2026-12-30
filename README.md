# RTL / VLSI Portfolio

[![Simulation](https://github.com/AndresFSanchezB/VLSI-RTL-portafolio/actions/workflows/sim.yml/badge.svg)](https://github.com/AndresFSanchezB/VLSI-RTL-portafolio/actions/workflows/sim.yml)

Digital design projects in Verilog by **Andrés Sánchez Beins**: RTL design, testbenches, fixed-point DSP, FPGA implementation on a Digilent Arty A7-35T with Xilinx Vivado 2024.2, and a first RTL-to-GDS run on sky130.

Projects 01 to 05 come from the *Advanced Digital Design* course (Fundación Fulgor); the rest are self-study. More exercises are in the [`verilator-practicas`](https://github.com/AndresFSanchezB/VLSI-RTL-portafolio/tree/verilator-practicas/practicas) branch. Work from the VLSI block of the UCR / Fundación CRUSA Semiconductor Device Design & Packaging Program will be added as it is completed.

## Projects

| # | Project | What it shows | Verification |
|---|---------|---------------|--------------|
| 01 | [LED shifter on FPGA](01-led-shifter-fpga) | Parameterized period counter and rotating shift register, switch-selectable speed, Vivado VIO/ILA cores for in-system debug on the Arty A7 | Directed testbench, on-board debug with ILA/VIO |
| 02 | [Accumulator](02-accumulator) | Adder, 4:1 input select and registered accumulator with overflow flag, mapped to board switches and LEDs | Directed testbench, waveform analysis |
| 03 | [4-operation ALU](03-alu-4op) | 16-bit combinational ALU: add, subtract, AND, OR | Directed testbench |
| 04 | [RTL to block diagram](04-rtl-to-block-diagram) | Block diagram derived from a given Verilog module (muxes, registers, adder, shift-based divide) | Design review |
| 05 | [IIR filter](05-iir-filter) | Fixed-point direct form I IIR filter, S(8,0) input to S(16,4) output, multiplier-free (arithmetic shifts), worst-case range analysis | **Self-checking testbench**: bit-exact and ideal reference models, 40,372 samples, 0 mismatches |
| 06 | [UART receiver](06-uart-receiver) | 8N1 receiver with a parameterized baud rate, two-flop input synchronizer and a four-state FSM with mid-bit sampling and start-bit glitch rejection | **Self-checking testbench**: drives two frames and compares each received byte; fails the build on any mismatch |
| 07 | [APB countdown timer](07-apb-timer) | Timer peripheral with an AMBA APB register interface (load, control, status); fixes two bugs of the first version, found by changing simulators | **Self-checking testbench**: exact countdown length for several loads, status flags and stop; fails the build on any error |
| 08 | [Reset and CDC synchronizers](08-reset-cdc-synchronizers) | Reset synchronizer (asynchronous assert, synchronous release), two-flop and three-flop data synchronizers | **Self-checking testbench**: 26 checks of exact latency, short pulses and reset release; fails the build on any error |
| 09 | [16-bit ALU, RTL to GDS](09-alu-rtl-to-gds) | Registered ALU with eight operations taken to a routed sky130 layout with LibreLane; DRC and LVS clean, timing met at the typical corner and still open at the slow one | **Self-checking testbench**: 16,289 checks against an independent reference model, 0 mismatches |
| 10 | [APB UART](10-apb-uart) | UART peripheral with AMBA APB registers: bus bridge, transmitter and the receiver of project 06; fixes a double write of the first bridge | **Self-checking testbench**: 264 checks with a protocol-compliant APB master, a line decoder and loopback; fails the build on any error |

## Repository layout

```
NN-project-name/
├── rtl/            synthesizable Verilog
├── tb/             testbenches
├── constraints/    Arty A7 pin constraints (.xdc), when the design runs on the board
├── ip/             Vivado block designs (ILA / VIO), when used
├── sim/            simulation-only helpers
└── docs/           block diagrams and waveforms
```

## Running the simulations

With [Icarus Verilog](https://steveicarus.github.io/iverilog/) 11 or newer:

```
make sim         # all testbenches
make iir_check   # one target: led, acc, alu, iir, iir_check, uart, apb, sync, alu16, apb_uart
make clean
```

GitHub Actions runs every testbench with Icarus Verilog on each push and fails the build if a self-checking testbench (IIR filter, UART receiver, APB timer, synchronizers, 16-bit ALU, APB UART) reports any error.

In Vivado, create a project inside `vivado/` (ignored by git) and add the `rtl/`, `tb/`, `constraints/` and `ip/` files of the project you want to build.

## Tools

Verilog-2005 · Xilinx Vivado 2024.2 (simulation, synthesis, implementation, ILA/VIO) · Icarus Verilog · LibreLane (sky130) · Digilent Arty A7-35T (xc7a35ticsg324-1L)
