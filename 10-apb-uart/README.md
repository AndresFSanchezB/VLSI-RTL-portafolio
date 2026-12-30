# 10 · APB UART

UART peripheral with an AMBA APB register interface: a bus bridge, a transmitter and the [receiver of project 06](../06-uart-receiver).

```
          ┌───────────────── apb_uart_top ─────────────────┐
          │                  ┌─────────┐                   │
APB  ◄───►│ apb_uart_bridge ─┤ uart_tx ├───────────────────┼──► serial_out
          │   (registers)    └─────────┘                   │
          │                  ┌───────────────┐             │
          │                ◄─┤ uart_receiver │◄────────────┼─── serial_in
          │                  └───────────────┘             │
          └────────────────────────────────────────────────┘
```

## Registers

| Address | Name | Access | Contents |
|---------|------|--------|----------|
| `0x00` | TXDATA | W | `[7:0]` byte to send; ignored while `tx_busy` is 1 |
| `0x04` | RXDATA | R | `[7:0]` last byte received; reading it clears `rx_valid` and `overrun` |
| `0x08` | STATUS | R | `[0]` rx_valid, `[1]` tx_busy, `[2]` overrun |

8N1 frames, with the baud rate set by `CLKS_PER_BIT` (217 is 115,200 baud at 25 MHz). Every APB transfer takes one wait state.

## Bug found in the first version

The first version of the bridge, in the practice branch, started an access whenever `PSEL && PENABLE`. `PREADY` is registered, so both signals are still high in the cycle where the transfer completes, and **a single APB write reached the UART twice**. The first testbench did not see it because it released the bus without waiting for `PREADY`.

The fix is to qualify the access with `!PREADY`. The testbench now uses a master that follows the protocol, and counts one write pulse per transfer.

The first version also had a stub in place of the UART, and a receive flag that lasted a single cycle, too short for software to read. The flag now stays set until RXDATA is read.

## Verification (`tb/tb_apb_uart.v`)

Self-checking testbench, 264 checks:

- APB: one wait state per transfer, `PREADY` low afterwards, a single write per transfer, unmapped addresses read 0;
- transmitter: an independent decoder on `serial_out` checks the start bit, data and stop bit; a write while busy sends nothing;
- receiver: byte driven by the testbench, `rx_valid`, overrun, and flags cleared by the read;
- loopback from `serial_out` to `serial_in` with `0x00`, `0xFF` and 18 random bytes.

Any failed check fails `make` and the CI build.

```
make apb_uart
```

Limitations: no FIFO, interrupt, parity or `PSLVERR`; the stop bit is not checked on reception, and the receiver limits `CLKS_PER_BIT` to 256. The receiver uses a synchronous reset and the other blocks an asynchronous one, so `rst_n` must stay low for at least one clock edge.
