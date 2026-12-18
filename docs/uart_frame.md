# UART Frame Format Reference

## 8N1 Configuration

This implementation uses the **8N1** format, one of the most common UART configurations:

- **8** data bits
- **N**o parity bit
- **1** stop bit

## Frame Structure

```
        ┌─────────────────── 1 bit ──────────────────┐
        │                                             │
  IDLE  │  START  │  D0  D1  D2  D3  D4  D5  D6  D7  │  STOP  │  IDLE
  (1)   │  (0)    │         8 data bits (LSB first)   │  (1)   │  (1)
```

**Total frame**: 10 bits (1 start + 8 data + 1 stop)

## Timing

| Parameter | Value |
|-----------|-------|
| System clock | 100 MHz (10 ns period) |
| Baud rate | 115200 bps |
| Clocks per bit | 868 (100,000,000 / 115,200) |
| Bit period | 8.68 us |
| Frame duration | 86.8 us |
| Effective data rate | 92,160 bytes/sec (115,200 / 10 bits per frame * 8 data bits) |

## Signal Levels

| State | Line Level |
|-------|-----------|
| Idle | HIGH (1) |
| Start bit | LOW (0) |
| Data bit 0 | value of bit 0 |
| Data bit 1 | value of bit 1 |
| ... | ... |
| Data bit 7 | value of bit 7 |
| Stop bit | HIGH (1) |

## Sampling Strategy

The receiver uses **mid-bit sampling** to maximize noise margin:

1. Detect falling edge (idle-to-start transition)
2. Wait **434 clock cycles** (half a bit period) to reach the center of the start bit
3. Sample and confirm the line is still LOW (valid start bit)
4. Wait **868 clock cycles** (one full bit period) to reach the center of each data bit
5. Sample each data bit at center
6. Wait one more bit period for the stop bit
