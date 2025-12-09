// ============================================================================
// DRAM Controller Testbench
// ============================================================================
// Module: dram_controller_tb
//
// Purpose:
//   Comprehensive testbench for DRAM controller verification.
//   Tests read, write, and refresh operations with proper timing.
//
// Test Coverage:
//   - Single write operation
//   - Single read operation
//   - Back-to-back operations
//   - Refresh cycle observation
//   - Address decomposition
//   - Data integrity
//
// ============================================================================

`timescale 1ns/1ps

module dram_controller_tb;

    // ========================================================================
    // Parameters
    // ========================================================================
    parameter CLK_PERIOD = 10;  // 10ns = 100MHz
    parameter BANK_ADDR_WIDTH = 2;
    parameter ROW_ADDR_WIDTH = 13;
    parameter COL_ADDR_WIDTH = 9;
    parameter DATA_WIDTH = 16;
    
    // ========================================================================
    // DUT Signals
    // ========================================================================
    reg clk;
    reg rst_n;
    
    // CPU interface
    reg [BANK_ADDR_WIDTH+ROW_ADDR_WIDTH+COL_ADDR_WIDTH-1:0] cpu_addr;
    reg [DATA_WIDTH-1:0] cpu_data_in;
    wire [DATA_WIDTH-1:0] cpu_data_out;
    reg cpu_read_req;
    reg cpu_write_req;
    wire cpu_ready;
    wire cpu_busy;
    wire cpu_data_valid;
    wire cpu_refresh_active;
    
    // DRAM interface
    wire [1:0] dram_ba;
    wire [ROW_ADDR_WIDTH-1:0] dram_addr;
    wire [DATA_WIDTH-1:0] dram_dq;
    wire dram_ras_n;
    wire dram_cas_n;
    wire dram_we_n;
    wire dram_cs_n;
    wire dram_cke;
    
    // ========================================================================
    // Test Statistics
    // ========================================================================
    integer test_count;
    integer pass_count;
    integer fail_count;
    
    // ========================================================================
    // Clock Generation
    // ========================================================================
    initial begin
        clk = 0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end
    
    // ========================================================================
    // DUT Instantiation
    // ========================================================================
    dram_controller_top #(
        .BANK_ADDR_WIDTH(BANK_ADDR_WIDTH),
        .ROW_ADDR_WIDTH(ROW_ADDR_WIDTH),
        .COL_ADDR_WIDTH(COL_ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .REFRESH_INTERVAL(100)  // Faster refresh for simulation
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .cpu_addr(cpu_addr),
        .cpu_data_in(cpu_data_in),
        .cpu_data_out(cpu_data_out),
        .cpu_read_req(cpu_read_req),
        .cpu_write_req(cpu_write_req),
        .cpu_ready(cpu_ready),
        .cpu_busy(cpu_busy),
        .cpu_data_valid(cpu_data_valid),
        .cpu_refresh_active(cpu_refresh_active),
        .dram_ba(dram_ba),
        .dram_addr(dram_addr),
        .dram_dq(dram_dq),
        .dram_ras_n(dram_ras_n),
        .dram_cas_n(dram_cas_n),
        .dram_we_n(dram_we_n),
        .dram_cs_n(dram_cs_n),
        .dram_cke(dram_cke)
    );
    
    // ========================================================================
    // DRAM Model Instantiation
    // ========================================================================
    dram_model_simple #(
        .ROW_ADDR_WIDTH(ROW_ADDR_WIDTH),
        .COL_ADDR_WIDTH(COL_ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH)
    ) dram_model (
        .clk(clk),
        .rst_n(rst_n),
        .dram_addr(dram_addr),
        .dram_dq(dram_dq),
        .dram_ras_n(dram_ras_n),
        .dram_cas_n(dram_cas_n),
        .dram_we_n(dram_we_n),
        .dram_cs_n(dram_cs_n),
        .dram_cke(dram_cke)
    );
    
    // ========================================================================
    // Test Tasks
    // ========================================================================
    
    // Task: Reset the DUT
    task reset_dut;
    begin
        $display("\n[%0t] === Resetting DUT ===", $time);
        rst_n = 0;
        cpu_read_req = 0;
        cpu_write_req = 0;
        cpu_addr = 0;
        cpu_data_in = 0;
        repeat(5) @(posedge clk);
        rst_n = 1;
        repeat(2) @(posedge clk);
        $display("[%0t] Reset complete\n", $time);
    end
    endtask
    
    // Task: Write data to DRAM
    task write_data;
        input [BANK_ADDR_WIDTH+ROW_ADDR_WIDTH+COL_ADDR_WIDTH-1:0] addr;
        input [DATA_WIDTH-1:0] data;
    begin
        test_count = test_count + 1;
        $display("[%0t] TEST #%0d: Write - Addr=0x%h, Data=0x%h", $time, test_count, addr, data);
        
        // Wait for controller ready
        wait(cpu_ready);
        @(posedge clk);
        
        // Issue write request
        cpu_addr = addr;
        cpu_data_in = data;
        cpu_write_req = 1;
        
        @(posedge clk);
        cpu_write_req = 0;
        
        // Wait for completion
        wait(cpu_ready);
        $display("[%0t] Write complete\n", $time);
        pass_count = pass_count + 1;
    end
    endtask
    
    // Task: Read data from DRAM
    task read_data;
        input [BANK_ADDR_WIDTH+ROW_ADDR_WIDTH+COL_ADDR_WIDTH-1:0] addr;
        input [DATA_WIDTH-1:0] expected_data;
        reg [DATA_WIDTH-1:0] read_value;
    begin
        test_count = test_count + 1;
        $display("[%0t] TEST #%0d: Read - Addr=0x%h, Expected=0x%h", $time, test_count, addr, expected_data);
        
        // Wait for controller ready
        wait(cpu_ready);
        @(posedge clk);
        
        // Issue read request
        cpu_addr = addr;
        cpu_read_req = 1;
        
        @(posedge clk);
        cpu_read_req = 0;
        
        // Wait for data valid
        wait(cpu_data_valid);
        read_value = cpu_data_out;
        
        // Verify data
        if (read_value === expected_data) begin
            $display("[%0t] Read complete - Data=0x%h [PASS]\n", $time, read_value);
            pass_count = pass_count + 1;
        end else begin
            $display("[%0t] Read complete - Data=0x%h [FAIL - Expected 0x%h]\n", 
                     $time, read_value, expected_data);
            fail_count = fail_count + 1;
        end
    end
    endtask
    
    // ========================================================================
    // Main Test Sequence
    // ========================================================================
    initial begin
        $display("\n");
        $display("========================================");
        $display("  DRAM Controller Testbench");
        $display("========================================");
        $display("Clock Period: %0d ns", CLK_PERIOD);
        $display("Row Address Width: %0d bits", ROW_ADDR_WIDTH);
        $display("Column Address Width: %0d bits", COL_ADDR_WIDTH);
        $display("Data Width: %0d bits", DATA_WIDTH);
        $display("========================================\n");
        
        // Initialize test counters
        test_count = 0;
        pass_count = 0;
        fail_count = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: Write operation (Bank 0, Row 0x123, Col 0x45)
        write_data(24'h012345, 16'hABCD);
        
        // Test 2: Read back written data
        read_data(24'h012345, 16'hABCD);
        
        // Test 3: Different bank write (Bank 1, Row 0x543, Col 0x21)
        write_data(24'h554321, 16'h1234);
        
        // Test 4: Read different address
        read_data(24'h554321, 16'h1234);
        
        // Test 5: Page Hit Test - Same row, different columns (Bank 0, Row 0x100)
        $display("\n[%0t] === Page Hit Test (Same Row Access) ===", $time);
        write_data(24'h010000, 16'hAAAA);  // Bank 0, Row 0x100, Col 0x00
        write_data(24'h010001, 16'hBBBB);  // Bank 0, Row 0x100, Col 0x01 (PAGE HIT!)
        write_data(24'h010002, 16'hCCCC);  // Bank 0, Row 0x100, Col 0x02 (PAGE HIT!)
        
        // Test 6: Sequential reads (should all be page hits)
        $display("\n[%0t] === Page Hit Read Test ===", $time);
        read_data(24'h010000, 16'hAAAA);   // PAGE HIT
        read_data(24'h010001, 16'hBBBB);   // PAGE HIT
        read_data(24'h010002, 16'hCCCC);   // PAGE HIT
        
        // Test 7: Page Miss Test - Different row (Bank 0, Row 0x200)
        $display("\n[%0t] === Page Miss Test (Different Row) ===", $time);
        write_data(24'h020000, 16'hDDDD);  // Bank 0, Row 0x200 (PAGE MISS - row change)
        read_data(24'h020000, 16'hDDDD);
        
        // Test 8: Multi-bank test - No page miss between different banks
        $display("\n[%0t] === Multi-Bank Test ===", $time);
        write_data(24'h030000, 16'h1111);  // Bank 0, Row 0x300
        write_data(24'h430000, 16'h2222);  // Bank 1, Row 0x300 (different bank)
        write_data(24'h830000, 16'h3333);  // Bank 2, Row 0x300
        write_data(24'hC30000, 16'h4444);  // Bank 3, Row 0x300
        read_data(24'h030000, 16'h1111);
        read_data(24'h430000, 16'h2222);
        read_data(24'h830000, 16'h3333);
        read_data(24'hC30000, 16'h4444);
        
        // Test 7: Observe refresh cycle
        $display("\n[%0t] === Refresh Cycle Test ===", $time);
        $display("[%0t] Waiting for refresh cycle...", $time);
        wait(cpu_refresh_active);
        $display("[%0t] Refresh started", $time);
        wait(!cpu_refresh_active);
        $display("[%0t] Refresh complete\n", $time);
        
        // Small delay before finishing
        repeat(10) @(posedge clk);
        
        // Print test summary
        $display("\n========================================");
        $display("  Test Summary");
        $display("========================================");
        $display("Total Tests: %0d", test_count);
        $display("Passed: %0d", pass_count);
        $display("Failed: %0d", fail_count);
        $display("========================================\n");
        
        if (fail_count == 0) begin
            $display("*** ALL TESTS PASSED ***\n");
        end else begin
            $display("*** SOME TESTS FAILED ***\n");
        end
        
        $finish;
    end
    
    // ========================================================================
    // Waveform Dump
    // ========================================================================
    initial begin
        $dumpfile("dram_controller.vcd");
        $dumpvars(0, dram_controller_tb);
    end
    
    // ========================================================================
    // Timeout Watchdog
    // ========================================================================
    initial begin
        #500000;  // 500us timeout
        $display("\n*** ERROR: Simulation timeout ***\n");
        $finish;
    end

endmodule
