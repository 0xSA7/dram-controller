// ============================================================================
// DRAM Controller Package - Shared Parameters and Definitions
// ============================================================================
// This package file contains all shared constants, parameters, and state
// definitions used across the DRAM controller modules.
//
// Purpose: Centralize configuration and maintain consistency across modules
// ============================================================================

`ifndef DRAM_PKG_VH
`define DRAM_PKG_VH

// ============================================================================
// DRAM Timing Parameters (in clock cycles)
// ============================================================================
// These values can be overridden via module parameters for different DRAM types

`define T_RCD_DEFAULT   3    // RAS to CAS delay (Row to Column)
`define T_RP_DEFAULT    3    // Row precharge time
`define T_RAS_DEFAULT   7    // Row active time
`define T_CAS_DEFAULT   2    // CAS latency (Column Access Strobe)
`define T_RC_DEFAULT    10   // Row cycle time (complete row cycle)
`define T_REF_DEFAULT   8    // Refresh cycle time

// ============================================================================
// Refresh Configuration
// ============================================================================

`define REFRESH_INTERVAL_DEFAULT  500   // Clock cycles between refresh cycles
`define REFRESH_ROWS_DEFAULT      8192  // Total number of rows to refresh

// ============================================================================
// Address and Data Width Defaults
// ============================================================================

`define ROW_ADDR_WIDTH_DEFAULT  13   // Typical SDRAM row address width
`define COL_ADDR_WIDTH_DEFAULT  9    // Typical SDRAM column address width
`define DATA_WIDTH_DEFAULT      16   // Data bus width in bits

// ============================================================================
// FSM State Encoding
// ============================================================================
// State machine states for DRAM controller operation
// Using localparam in modules, but defining bit width here

`define FSM_STATE_WIDTH  4

// State definitions (use these consistently across modules)
`define STATE_IDLE        4'd0   // Idle - waiting for request or refresh
`define STATE_ACTIVATE    4'd1   // Row activation - assert RAS
`define STATE_RCD_WAIT    4'd2   // Wait for tRCD timing
`define STATE_READ_CAS    4'd3   // Read operation - assert CAS
`define STATE_READ_WAIT   4'd4   // Wait for CAS latency
`define STATE_READ_DATA   4'd5   // Capture read data
`define STATE_WRITE_CAS   4'd6   // Write operation - assert CAS+WE
`define STATE_WRITE_DATA  4'd7   // Drive write data
`define STATE_PRECHARGE   4'd8   // Row precharge
`define STATE_REFRESH     4'd9   // Auto-refresh cycle

// ============================================================================
// DRAM Command Encodings
// ============================================================================
// Standard SDRAM command truth table
// Format: {RAS_N, CAS_N, WE_N}

`define CMD_NOP          3'b111   // No operation
`define CMD_ACTIVATE     3'b011   // Row activation
`define CMD_READ         3'b101   // Read with auto-precharge
`define CMD_WRITE        3'b100   // Write with auto-precharge
`define CMD_PRECHARGE    3'b010   // Precharge
`define CMD_AUTO_REFRESH 3'b001   // Auto-refresh
`define CMD_LOAD_MODE    3'b000   // Load mode register

`endif // DRAM_PKG_VH
