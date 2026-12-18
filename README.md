# UART Transmitter & Receiver in Verilog

A complete UART (Universal Asynchronous Receiver-Transmitter) implementation in Verilog, synthesized and verified using Xilinx Vivado. The design targets a **100 MHz** system clock with a **115200** baud rate and includes both transmitter (Tx) and receiver (Rx) modules with full simulation testbenches.

---

## Features

- **8N1 frame format** &mdash; 1 start bit, 8 data bits (LSB first), 1 stop bit, no parity
- **Configurable baud rate** via `clks_per_bit` / `clk_per_bit` parameters (default: 868 = 100 MHz / 115200)
- **FSM-based** design for both Tx and Rx
- **Loopback testbench** connecting Tx output directly to Rx input for end-to-end verification
- **Standalone Rx testbench** with bit-accurate serial stimulus
- Synthesizable on Xilinx 7-Series FPGAs (verified on **xc7s100fgga676-1Q**)

---

## Repository Structure

```
uart/
├── rtl/
│   ├── uart_tx.v            # UART Transmitter module (Tx_)
│   └── uart_rx.v            # UART Receiver module (reciver)
├── sim/
│   ├── uart_rx_tb.v         # Standalone Rx testbench (sends 0x37)
│   └── uart_loopback_tb.v   # Tx-to-Rx loopback testbench (8 test vectors)
├── docs/
│   ├── uart_frame.md        # UART frame format reference
│   └── fsm_description.md   # Tx & Rx state machine documentation
├── Rx/                      # Vivado project — Receiver
├── Tx/                      # Vivado project — Transmitter + Loopback
├── .gitignore
└── README.md
```

---

## Module Interface

### Transmitter (`Tx_`)

| Port | Direction | Width | Description |
|------|-----------|-------|-------------|
| `i_clk` | Input | 1 | System clock (100 MHz) |
| `i_tx_byte` | Input | 8 | Parallel data byte to transmit |
| `i_tx_dv` | Input | 1 | Data valid — pulse high for one clock to begin transmission |
| `o_tx_bit` | Output | 1 | Serial output line (idles high) |
| `o_tx_active` | Output | 1 | High while a transmission is in progress |
| `o_tx_done` | Output | 1 | Pulses high for one clock cycle when transmission completes |

### Receiver (`reciver`)

| Port | Direction | Width | Description |
|------|-----------|-------|-------------|
| `i_clk` | Input | 1 | System clock (100 MHz) |
| `i_reciver_bit` | Input | 1 | Serial input line |
| `o_recived_byte` | Output | 8 | Parallel received data byte |
| `o_rx_dv` | Output | 1 | Data valid — pulses high for one clock when a byte is ready |

---

## How It Works

### UART Frame (8N1)

```
     ┌─────┐     ┌───┬───┬───┬───┬───┬───┬───┬───┐     ┌─────┐
Idle │  1  │Start│ D0│ D1│ D2│ D3│ D4│ D5│ D6│ D7│Stop │  1  │ Idle
─────┘     └─ 0 ─┘   │   │   │   │   │   │   │   └─ 1 ─┘     └─────
                      └───┴───┴───┴───┴───┴───┘
                           LSB first
```

Each bit period = **868 clock cycles** at 100 MHz / 115200 baud.

### Transmitter FSM

```
 IDLE ──(i_tx_dv=1)──► START_BIT ──(868 clks)──► DATA_BITS ──(8 bits)──► STOP_BIT ──(868 clks)──► CLEANUP ──► IDLE
```

1. **IDLE** &mdash; Line held high. Waits for `i_tx_dv` pulse; latches `i_tx_byte`.
2. **START_BIT** &mdash; Drives line low for one bit period (868 clocks).
3. **DATA_BITS** &mdash; Shifts out 8 data bits, LSB first, one bit period each.
4. **STOP_BIT** &mdash; Drives line high for one bit period; asserts `o_tx_done`.
5. **CLEANUP** &mdash; Deasserts `o_tx_done`; returns to IDLE.

### Receiver FSM

```
 IDLE ──(line=0)──► RX_START_BIT ──(434 clks, sample)──► RX_DATA_BITS ──(8 bits)──► RX_STOP_BIT ──► CLEANUP ──► IDLE
```

1. **IDLE** &mdash; Waits for falling edge (start bit = 0).
2. **RX_START_BIT** &mdash; Counts to mid-bit (434 clocks), samples to confirm still low.
3. **RX_DATA_BITS** &mdash; Samples each data bit at mid-bit, LSB first, for 8 bits.
4. **RX_STOP_BIT** &mdash; Waits one full bit period; asserts `o_rx_dv`.
5. **CLEANUP** &mdash; Deasserts `o_rx_dv`; returns to IDLE.

---

## Simulation

### Standalone Rx Test (`sim/uart_rx_tb.v`)

Sends byte `0x37` as a serialized UART frame and checks the receiver output.

```
Expected output:
  Test Passed - Correct Byte Received
```

### Loopback Test (`sim/uart_loopback_tb.v`)

Connects `Tx_` output directly to `reciver` input and transmits 8 test vectors:

| # | Sent | Pattern | Purpose |
|---|------|---------|---------|
| 1 | `0x3F` | `0011_1111` | General pattern |
| 2 | `0x00` | `0000_0000` | All zeros |
| 3 | `0xFF` | `1111_1111` | All ones |
| 4 | `0xA5` | `1010_0101` | Alternating bits |
| 5 | `0x5A` | `0101_1010` | Inverse alternating |
| 6 | `0x01` | `0000_0001` | Only LSB set |
| 7 | `0x80` | `1000_0000` | Only MSB set |
| 8 | `0x37` | `0011_0111` | Arbitrary value |

```
Expected output:
  t=...  PASS  sent 0x3f  received 0x3f
  t=...  PASS  sent 0x00  received 0x00
  t=...  PASS  sent 0xff  received 0xff
  t=...  PASS  sent 0xa5  received 0xa5
  t=...  PASS  sent 0x5a  received 0x5a
  t=...  PASS  sent 0x01  received 0x01
  t=...  PASS  sent 0x80  received 0x80
  t=...  PASS  sent 0x37  received 0x37
```

### Running in Vivado

1. Open the Vivado project (`Rx/Rx.xpr` or `Tx/project_1/project_1.xpr`)
2. In the **Flow Navigator**, click **Run Simulation** > **Run Behavioral Simulation**
3. In the Tcl console, type `run all` or set runtime to `-all`
4. Check the transcript for PASS/FAIL messages

Alternatively, run from the command line:

```bash
# Compile
xvlog rtl/uart_tx.v rtl/uart_rx.v sim/uart_loopback_tb.v

# Elaborate
xelab -debug typical uart_sim -s uart_sim

# Simulate
xsim uart_sim -runall
```

---

## Synthesis

The receiver module has been synthesized targeting the **Xilinx Spartan-7 xc7s100fgga676-1Q** using Vivado 2025.2. Full synthesis completed successfully with minimal resource utilization.

---

## Parameters

Both modules expose a configurable parameter for the number of clock cycles per UART bit:

| Module | Parameter | Default | Formula |
|--------|-----------|---------|---------|
| `Tx_` | `clk_per_bit` | 868 | `clock_freq / baud_rate` |
| `reciver` | `clks_per_bit` | 868 | `clock_freq / baud_rate` |

To target a different baud rate or clock frequency, override the parameter at instantiation:

```verilog
// Example: 50 MHz clock, 9600 baud → 50_000_000 / 9600 = 5208
Tx_ #(.clk_per_bit(5208)) my_tx ( ... );
reciver #(.clks_per_bit(5208)) my_rx ( ... );
```

---

## Tools & Environment

- **HDL**: Verilog (IEEE 1364-2005)
- **Synthesis & Simulation**: Xilinx Vivado 2025.2
- **Target FPGA**: Xilinx Spartan-7 (xc7s100fgga676-1Q)

---

## Author

**Ayoub** — Design and verification

---

## License

This project is provided for educational purposes. Feel free to use, modify, and distribute.
