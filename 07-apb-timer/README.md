# 07 · APB countdown timer

Countdown timer peripheral with an AMBA APB register interface, in Verilog.

## Registers

| Address | Register | Access | Function |
| --- | --- | --- | --- |
| `0x00` | Load | R/W | Countdown value (`WIDTH` bits, 8 by default) |
| `0x04` | Control | R/W | Bit 0: writing 1 loads the counter and starts it, writing 0 stops it |
| `0x08` | Status | R | Bit 0: `timer_done`, set when the count reaches zero and kept until the next start |

## Design (`rtl/apb_timer.v`)

- **APB write path:** a write takes effect when `psel`, `penable` and `pwrite` are all high. The read path is combinational.
- **Counter:** one block owns `running`, `count` and `timer_done`. A start loads `count` from the load register and clears `timer_done`; the counter then decrements each clock and, at zero, sets `timer_done` and stops. With a load value of N, `timer_done` rises N + 1 clocks after the start write.

### Bugs fixed from the first version

The first version, simulated with Verilator, had two design bugs that its testbench did not catch:

1. `running` was driven from two `always` blocks, the APB write path and the counter. Synthesis tools reject or flag a signal with more than one driver.
2. Starting the timer did not load the counter. After reset `count` was 0, so the first start finished in one clock without counting; the next start counted down the previous value instead of the new one.

The bugs showed up when the testbench was run in Icarus Verilog, a 4-state simulator. In the original testbench the clock register had no initial value, so in Icarus it stayed at X and nothing ran. Verilator turns X into 0, which hid that problem, and the testbench only printed values, so the wrong counts went unnoticed.

## Waveform

![GTKWave capture of a countdown with a load of 5](docs/apb_timer_waves.png)

A load of 5 is written to `0x00`, then a start is written to `0x04`. `count` appears twice, in decimal and as an analog step plot: it goes from 5 to 0, one step per clock, and `timer_done` rises on the next clock, N + 1 clocks after the start write.

## Verification (`tb/tb_apb_timer.v`)

A self-checking testbench. It drives APB transfers on the falling clock edge and checks:

- register values after reset and the load register read-back;
- for loads of 5, 3 and 10: `timer_done` clears on start, rises exactly N + 1 clocks later, reads back as 1, and the timer stops;
- that writing 0 to the control register stops a running countdown before it finishes.

Any failed check, or a timer that never finishes (watchdog), ends the simulation with `$fatal`, which fails `make` and the CI build. The same testbench fails on the first version of the design.

```
make apb
```
