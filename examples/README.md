# Examples and Usage Patterns

This directory contains example configurations and usage patterns for the DRAM controller.

## Basic Usage Example

### Instantiation Template

```verilog
module top_level (
    input wire clk,
    input wire rst_n,
    // ... other signals
);

    // DRAM Controller signals
    wire [21:0] dram_addr_bus;
    wire [15:0] dram_data_in;
    wire [15:0] dram_data_out;
    wire dram_read_req, dram_write_req;
    wire dram_ready, dram_busy;
    
    // DRAM physical interface
    wire [12:0] dram_addr;
    wire [15:0] dram_dq;
    wire dram_ras_n, dram_cas_n, dram_we_n;
    wire dram_cs_n, dram_cke;

    // Instantiate DRAM Controller
    dram_controller_top #(
        .ROW_ADDR_WIDTH(13),
        .COL_ADDR_WIDTH(9),
        .DATA_WIDTH(16),
        .T_RCD(3),
        .T_RP(3),
        .T_CAS(2),
        .REFRESH_INTERVAL(500)
    ) dram_ctrl (
        .clk(clk),
        .rst_n(rst_n),
        
        // CPU interface
        .cpu_addr(dram_addr_bus),
        .cpu_data_in(dram_data_in),
        .cpu_data_out(dram_data_out),
        .cpu_read_req(dram_read_req),
        .cpu_write_req(dram_write_req),
        .cpu_ready(dram_ready),
        .cpu_busy(dram_busy),
        .cpu_data_valid(dram_data_valid),
        .cpu_refresh_active(dram_refresh_active),
        
        // DRAM interface
        .dram_addr(dram_addr),
        .dram_dq(dram_dq),
        .dram_ras_n(dram_ras_n),
        .dram_cas_n(dram_cas_n),
        .dram_we_n(dram_we_n),
        .dram_cs_n(dram_cs_n),
        .dram_cke(dram_cke)
    );

endmodule
```

## Configuration Examples

### Fast DRAM (Aggressive Timing)
```verilog
dram_controller_top #(
    .T_RCD(2),              // Faster RAS-to-CAS
    .T_RP(2),               // Faster precharge
    .T_CAS(1),              // Lower CAS latency
    .REFRESH_INTERVAL(400)  // More frequent refresh
) fast_dram_ctrl ( /* ... */ );
```

### Slow DRAM (Conservative Timing)
```verilog
dram_controller_top #(
    .T_RCD(5),              // Slower RAS-to-CAS
    .T_RP(5),               // Slower precharge
    .T_CAS(3),              // Higher CAS latency
    .REFRESH_INTERVAL(700)  // Less frequent refresh
) slow_dram_ctrl ( /* ... */ );
```

### Wider Data Bus
```verilog
dram_controller_top #(
    .DATA_WIDTH(32),        // 32-bit data bus
    .ROW_ADDR_WIDTH(13),
    .COL_ADDR_WIDTH(10)     // Adjusted for larger capacity
) wide_dram_ctrl ( /* ... */ );
```

## Common Usage Patterns

### Read Operation
```verilog
// Wait for controller ready
wait (cpu_ready);

// Issue read request
@(posedge clk);
cpu_addr <= 22'h123456;
cpu_read_req <= 1'b1;

// Deassert after one cycle
@(posedge clk);
cpu_read_req <= 1'b0;

// Wait for data valid
wait (cpu_data_valid);
read_data <= cpu_data_out;
```

### Write Operation
```verilog
// Wait for controller ready
wait (cpu_ready);

// Issue write request
@(posedge clk);
cpu_addr <= 22'h123456;
cpu_data_in <= 16'hABCD;
cpu_write_req <= 1'b1;

// Deassert after one cycle
@(posedge clk);
cpu_write_req <= 1'b0;

// Wait for completion
wait (cpu_ready);
```

### Burst Read Example
```verilog
for (i = 0; i < 8; i = i + 1) begin
    // Wait for ready
    while (!cpu_ready) @(posedge clk);
    
    // Issue read
    @(posedge clk);
    cpu_addr <= base_addr + i;
    cpu_read_req <= 1'b1;
    
    @(posedge clk);
    cpu_read_req <= 1'b0;
    
    // Wait for data
    wait (cpu_data_valid);
    buffer[i] <= cpu_data_out;
end
```

## Timing Calculation

### Read Latency
```
Read Latency = 1 (ACTIVATE) + T_RCD + 1 (READ_CAS) + T_CAS + 1 (READ_DATA) + T_RP
Default: 1 + 3 + 1 + 2 + 1 + 3 = 11 cycles
```

### Write Latency
```
Write Latency = 1 (ACTIVATE) + T_RCD + 1 (WRITE_CAS) + 2 (WRITE_DATA) + T_RP
Default: 1 + 3 + 1 + 2 + 3 = 10 cycles
```

### Throughput
```
Max Read Throughput = Clock_Frequency / Read_Latency
Example: 100 MHz / 11 cycles ≈ 9.09 M reads/sec
```

## See Also

- [Main README](../README.md) - Project overview
- [Architecture Guide](../docs/architecture.md) - Detailed design
- [Testbench](../tb/dram_controller_tb.v) - Working examples
