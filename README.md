# INTEGRATED-UART-TX-RX-

# UART Transceiver (TX + RX) in Verilog

A configurable UART transmitter and receiver with a loopback top module, verified in simulation with a self-checking testbench.

## Features
- 8 data bits, LSB first
- Optional parity (even / odd)
- 1 or 2 stop bits
- Parity error and frame error flags
- Two-flop synchronizer on the RX input, mid-bit sampling
- Recovery from a line stuck low (`WAIT_HIGH` state)
- Parameter `CLK_PER_BIT` (default 5208 = 50 MHz clock at 9600 baud)

## Frame format
```
IDLE(1) | START(0) | D0 D1 D2 D3 D4 D5 D6 D7 | [PARITY] | STOP(1) [STOP(1)] | IDLE(1)
```
Parity: `parity_type = 0` is even, `1` is odd. Stop bits: `stop_bits = 0` is 1 stop bit, `1` is 2.

## Repository structure
```
rtl/
  uart_tx.v      UART_TX  - transmitter FSM
  uart_rx.v      UART_RX  - receiver FSM
  uart_top.v     uart_top - TX and RX connected in loopback
tb/
  tb_uart_top.v  end-to-end testbench (TX -> RX)
```

## Ports (`uart_top`)
| Port | Dir | Description |
|------|-----|-------------|
| `clk`, `rst` | in | Clock, asynchronous reset (active high) |
| `tx_start` | in | Pulse to start sending `tx_data` |
| `tx_data[7:0]` | in | Byte to transmit |
| `parity_enable` | in | 1 = parity on |
| `parity_type` | in | 0 = even, 1 = odd |
| `stop_bits` | in | 0 = 1 stop bit, 1 = 2 stop bits |
| `tx_busy`, `tx_done` | out | Transmitter status |
| `rx_data[7:0]` | out | Received byte |
| `rx_done` | out | 1-cycle pulse when a byte has been received |
| `parity_error`, `frame_error` | out | Valid when `rx_done` is high |
| `serial_out` | out | Serial line (debug probe) |

## Parameters
| Parameter | Default | Meaning |
|-----------|---------|---------|
| `CLK_PER_BIT` | 5208 | Clock cycles per bit = clock frequency / baud rate |

Example: 50 MHz clock, 9600 baud gives 50,000,000 / 9600 = 5208.

## Design notes
- **TX:** FSM with states IDLE, START, DATA, PARITY, STOP. Configuration and data are latched when `tx_start` is seen in IDLE, so changing inputs mid-frame has no effect. A `tx_start` while `tx_busy` is high is ignored.
- **RX:** FSM with states IDLE, START, DATA, PARITY, STOP, WAIT_HIGH. The start bit is re-checked at its midpoint, so short glitches are rejected. Data bits are sampled at the middle of each bit. If the stop bit is low, `frame_error` is set and the receiver waits in WAIT_HIGH until the line returns high, so a line stuck low produces only one `rx_done`.

## Simulation (Icarus Verilog)
```
iverilog -o sim rtl/uart_tx.v rtl/uart_rx.v rtl/uart_top.v tb/tb_uart_top.v
vvp sim
```
The testbench uses `CLK_PER_BIT = 16` to keep simulation fast.

## Tests (`tb/tb_uart_top.v`)
1. No parity, 1 stop bit (0xA5)
2. Even parity, 2 stop bits (0x3C)
3. Odd parity, 1 stop bit (0x55)
4. Back-to-back bytes (0x00 then 0xFF)
5. Write while the transmitter is busy (second byte must be ignored)

Each test prints PASS or FAIL with the received value and error flags.

## Limitations
- Verified in simulation only; not tested on hardware.
- No FIFO or buffering; one byte at a time.
- TX and RX share one configuration and one clock, so baud-rate mismatch is not tested.
- Error injection (bad parity, bad stop bit, line stuck low) is not covered, because the loopback top cannot corrupt the serial line.

## Possible improvements
- Add TX/RX FIFOs
- 16x oversampling on the RX
- Separate TX and RX configuration
- Error-injection tests and hardware validation on an FPGA board

## License
MIT (add a `LICENSE` file if you want to publish under this license).
