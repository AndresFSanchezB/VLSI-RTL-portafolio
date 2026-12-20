# 06 · UART receiver

8N1 UART receiver (8 data bits, no parity, 1 stop bit) in Verilog.

## Design (`rtl/uart_receiver.v`)

- **Baud rate set by a parameter:** `CLKS_PER_BIT` clock cycles per bit. The testbench uses 217, which is 115,200 baud with a 25 MHz clock.
- **Two-flop synchronizer** on `serial_in`, because the line is asynchronous to the receiver clock.
- **Four-state FSM:**
  - `IDLE` waits for the falling edge of the start bit.
  - `START` checks the line again at the middle of the start bit and goes back to `IDLE` if it was only a glitch.
  - `RECV` samples each data bit at its middle, least significant bit first.
  - `STOP` waits one bit time, then presents the byte on `data_out` with a one-cycle `data_ready` pulse.

Limitations: the stop bit is not checked, so a framing error is not flagged, and the 8-bit sample counter limits `CLKS_PER_BIT` to 256.

## Verification (`tb/tb_uart_receiver.v`)

The testbench drives two UART frames (`0x3C` and `0x2F`) bit by bit on `serial_in`, counts every `data_ready` pulse and compares each received byte with the one it sent. If a byte is missing or wrong, the simulation ends with `$fatal`, which fails `make` and the CI build.

```
make uart
```
