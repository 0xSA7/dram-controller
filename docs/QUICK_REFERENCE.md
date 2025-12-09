# Quick Reference: Enhanced DRAM Controller

## Key Code Snippets

### 1. Address Decoder - Bank Support
```verilog
// NEW: Extract bank address from CPU address
assign bank_addr = cpu_addr[23:22];  // 2 MSBs
assign row_addr  = cpu_addr[21:9];   // Middle 13 bits
assign col_addr  = cpu_addr[8:0];    // Lower 9 bits
```

### 2. FSM - Open Row Tracking
```verilog
// NEW: Track currently open row/bank
reg row_open;              // Is a row currently open?
reg [1:0] active_bank;     // Which bank?
reg [12:0] active_row;     // Which row?

// Page hit detection in STATE_IDLE:
if (row_open && (req_bank_addr == active_bank) && (req_row_addr == active_row)) begin
    // PAGE HIT - Skip activate!
    next_state = (cpu_read_req) ? STATE_READ_CAS : STATE_WRITE_CAS;
end
```

### 3. FSM - Keep Rows Open
```verilog
// OLD: Always precharge after operation
STATE_READ_DATA: next_state = STATE_PRECHARGE;

// NEW: Return to IDLE, keep row open
STATE_READ_DATA: next_state = STATE_IDLE;  // Keep row open!
```

### 4. Command Generator - Bank Output
```verilog
// NEW: Output bank address for all commands
if (cmd_activate) begin
    dram_ba <= bank_addr;      // Select bank
    dram_addr <= row_addr;     // Select row
end

if (cmd_read) begin
    dram_ba <= bank_addr;      // Select bank
    dram_addr <= col_addr;     // Select column
end
```

### 5. FSM - Smart Precharge Logic
```verilog
STATE_PRECHARGE: begin
    if (timing_done) begin
        if (refresh_pending)
            next_state = STATE_REFRESH;        // Refresh needed
        else if (cpu_read_req || cpu_write_req)
            next_state = STATE_ACTIVATE;       // New operation pending
        else
            next_state = STATE_IDLE;
    end
end
```

## State Machine Flow Comparison

### Before (Always Precharge):
```
┌──────┐
│ IDLE │◄──────────────────┐
└───┬──┘                    │
    │ request              │
    ▼                      │
┌──────────┐               │
│ ACTIVATE │               │
└────┬─────┘               │
     │ wait tRCD           │
     ▼                     │
┌──────────┐               │
│READ/WRITE│               │
└────┬─────┘               │
     │                     │
     ▼                     │
┌───────────┐              │
│ PRECHARGE │──────────────┘
└───────────┘
   (7+ cycles per access)
```

### After (Page Hit Optimization):
```
┌──────┐◄──────────┐
│ IDLE │           │ (row stays open)
└───┬──┘           │
    │              │
    ├──Same Row────┤ PAGE HIT (3-4 cycles)
    │              │
    ▼              │
┌──────────┐       │
│READ/WRITE│───────┘
└──────────┘

    │
    ├──Different Row──► PRECHARGE → ACTIVATE → READ/WRITE → IDLE
    │                   (8 cycles, but next hit is fast)
    │
    ├──Refresh─────────► PRECHARGE → REFRESH → IDLE
    │
    └──No Row Open─────► ACTIVATE → READ/WRITE → IDLE
```

## Performance Metrics

### Cycle Count Comparison
```
Operation          | Before | After (Hit) | After (Miss)
-------------------|--------|-------------|-------------
First Access       |   7    |      7      |      8
Sequential (×10)   |  70    |     34      |     80
Random (×10)       |  70    |     70      |     80
Block Transfer 256B|  896   |    391      |    1024

Average (70% hits) |   7    |    4.2      |    n/a
                   |        | (40% faster)|
```

## Integration Checklist

When integrating this enhanced controller:

- [ ] Update `cpu_addr` width: 22-bit → 24-bit
- [ ] Add `dram_ba[1:0]` output to DRAM interface
- [ ] Verify timing parameters match your DRAM chip
- [ ] Test page hit scenario (sequential access)
- [ ] Test page miss scenario (random access)
- [ ] Test refresh behavior with open rows
- [ ] Monitor `dram_ba` signals in simulation

## Signal Changes Summary

| Signal        | Before      | After          | Notes                    |
|---------------|-------------|----------------|--------------------------|
| cpu_addr      | [21:0]      | [23:0]         | Added 2-bit bank         |
| dram_ba       | N/A         | [1:0]          | New bank output          |
| dram_addr     | [12:0]      | [12:0]         | Unchanged                |
| FSM states    | 10 states   | 10 states      | Logic changed            |
| Open rows     | 0           | 1 (per bank)   | Tracks active row        |

## Common Pitfalls to Avoid

❌ **Don't** forget to precharge before refresh
✅ **Do** check `row_open` flag before issuing refresh

❌ **Don't** compare only row address (ignore bank)
✅ **Do** compare both `active_bank` AND `active_row` for page hit

❌ **Don't** keep rows open indefinitely
✅ **Do** precharge when switching banks or during refresh

## Debug Tips

### Verify Page Hit in Simulation:
```verilog
// Look for this sequence in waveform:
1. IDLE state
2. READ_CAS state (no ACTIVATE!)
3. Back to IDLE with row_open = 1
```

### Verify Page Miss in Simulation:
```verilog
// Look for this sequence:
1. IDLE state with row_open = 1
2. PRECHARGE state
3. ACTIVATE state
4. READ/WRITE state
5. IDLE with new row_open
```

### Monitor These Signals:
- `row_open` - Should be 1 most of the time
- `active_bank` - Should match current bank
- `active_row` - Should match current row
- `dram_ba` - Should output correct bank on commands
- `miss_req` - Should pulse on page misses

---

**For complete details, see ENHANCEMENTS.md**
