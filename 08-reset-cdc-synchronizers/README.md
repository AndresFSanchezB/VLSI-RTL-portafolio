# 08 · Reset and clock-domain-crossing synchronizers

The basic blocks that bring asynchronous signals safely into a clock domain, in Verilog.

## Design

| File | Block | Behavior |
|------|-------|----------|
| `rtl/reset_sync.v` | Reset synchronizer | Asserts at once (asynchronous), releases on the second clock edge (synchronous), so every flip-flop leaves reset in the same cycle |
| `rtl/cdc_sync.v` | Two-flop synchronizer | Single-bit input, two clock edges of latency |
| `rtl/sync3_stage.v` | Three-flop synchronizer | One more stage: more time for metastability to settle, in exchange for one more cycle of latency |
| `rtl/top_with_sync.v` | Top | Reset synchronizer and two-flop data synchronizer together |

These synchronizers are for **single-bit levels**. The input has to stay stable for longer than one period of the destination clock, and a multi-bit bus needs another scheme (Gray code, handshake or an asynchronous FIFO).

## Verification (`tb/tb_synchronizers.v`)

Self-checking testbench with 26 checks:

- the reset asserts without a clock edge, holds for one edge and releases on the second one;
- a reset pulse that falls between two clock edges is still caught;
- a data level reaches the output after exactly two edges (two-flop) and three edges (three-flop), rising and falling;
- a data pulse that falls between two edges is lost, which is the limitation described above.

Any failed check ends the simulation with `$fatal`, which fails `make` and the CI build.

RTL simulation does not model metastability. The testbench checks behavior and latency, not the MTBF of the synchronizer.

```
make sync
```
