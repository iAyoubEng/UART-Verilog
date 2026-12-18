# Finite State Machine Descriptions

## Transmitter FSM (`Tx_`)

The transmitter uses a 5-state FSM to serialize a parallel byte onto the UART line.

### State Diagram

```
                    i_tx_dv = 1
            ┌───────────────────────┐
            │                       v
        ┌───────┐           ┌─────────────┐
   ┌───>│ IDLE  │           │  START_BIT  │
   │    │ (s0)  │           │    (s1)     │
   │    └───────┘           └──────┬──────┘
   │                               │ 868 clocks
   │    ┌───────┐           ┌──────v──────┐
   │    │CLEANUP│           │  DATA_BITS  │◄──┐
   │    │ (s4)  │           │    (s2)     │───┘ 8 bits
   │    └───┬───┘           └──────┬──────┘    (868 clks each)
   │        │                      │
   │        │               ┌──────v──────┐
   │        │               │  STOP_BIT   │
   └────────┘               │    (s3)     │
                            └──────┬──────┘
                                   │ 868 clocks
                            ┌──────v──────┐
                            │   CLEANUP   │
                            │    (s4)     │
                            └─────────────┘
```

### State Descriptions

| State | Code | Line Output | Actions |
|-------|------|-------------|---------|
| **IDLE** | 0 | HIGH (1) | Wait for `i_tx_dv`; latch `i_tx_byte` on start |
| **START_BIT** | 1 | LOW (0) | Count 868 clocks for one bit period |
| **DATA_BITS** | 2 | `data[index]` | Shift out bits 0-7 (LSB first), 868 clocks each |
| **STOP_BIT** | 3 | HIGH (1) | Count 868 clocks; assert `o_tx_done` at end |
| **CLEANUP** | 4 | HIGH (1) | Deassert `o_tx_done`; return to IDLE |

### Key Signals

- `r_clk_count [9:0]` — Counts clock cycles within each bit period
- `r_bit_index [2:0]` — Tracks current data bit (0 to 7)
- `r_tx_data [7:0]` — Latched copy of the input byte
- `r_tx_active` — HIGH during active transmission (START through STOP)
- `r_tx_done` — One-clock pulse at end of STOP_BIT

---

## Receiver FSM (`reciver`)

The receiver uses a 5-state FSM to deserialize the UART line into a parallel byte.

### State Diagram

```
                    line = 0
            ┌───────────────────────┐
            │                       v
        ┌───────┐           ┌──────────────┐
   ┌───>│ IDLE  │           │ RX_START_BIT │
   │    │ (s0)  │           │     (s1)     │
   │    └───────┘           └──────┬───────┘
   │                               │ 434 clocks (mid-bit sample)
   │    ┌───────┐           ┌──────v───────┐
   │    │CLEANUP│           │ RX_DATA_BITS │◄──┐
   │    │ (s4)  │           │     (s2)     │───┘ 8 bits
   │    └───┬───┘           └──────┬───────┘    (868 clks each)
   │        │                      │
   │        │               ┌──────v───────┐
   │        │               │ RX_STOP_BIT  │
   └────────┘               │     (s3)     │
                            └──────┬───────┘
                                   │ 868 clocks
                            ┌──────v───────┐
                            │   CLEANUP    │
                            │     (s4)     │
                            └──────────────┘
```

### State Descriptions

| State | Code | Actions |
|-------|------|---------|
| **IDLE** | 0 | Wait for line to go LOW (start bit detection) |
| **RX_START_BIT** | 1 | Count to mid-bit (434 clocks); sample to confirm LOW; if HIGH, false start — return to IDLE |
| **RX_DATA_BITS** | 2 | Count 868 clocks per bit; sample at center; store in `r_rx_byte[index]`; repeat for 8 bits |
| **RX_STOP_BIT** | 3 | Count 868 clocks; assert `o_rx_dv` at end |
| **CLEANUP** | 4 | Deassert `o_rx_dv`; return to IDLE |

### Key Signals

- `r_clk_count [9:0]` — Counts clock cycles for timing
- `r_bit_index [2:0]` — Tracks current data bit (0 to 7)
- `r_rx_byte [7:0]` — Assembles the received byte
- `r_rx_dv` — One-clock pulse when a complete byte is ready
