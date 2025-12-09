// ============================================================================
// DRAM Controller Finite State Machine
// ============================================================================
// Module: dram_fsm
//
// Purpose:
//   Implements the main control state machine for DRAM operations.
//   Sequences through states to perform read, write, and refresh operations
//   while respecting DRAM timing constraints.
//
// Responsibilities:
//   - Manage state transitions for DRAM operations
//   - Prioritize refresh requests over CPU requests
//   - Control timing generator and command generator
//   - Generate status signals (ready, busy, data valid)
//   - Coordinate between different operational phases
//
// Design Pattern: Mealy/Moore hybrid state machine
// ============================================================================

`ifndef DRAM_PKG_VH
    `include "dram_pkg.vh"
`endif

module dram_fsm #(
    parameter T_RCD = `T_RCD_DEFAULT,
    parameter T_RP  = `T_RP_DEFAULT,
    parameter T_CAS = `T_CAS_DEFAULT,
    parameter T_REF = `T_REF_DEFAULT
)(
    // Clock and reset
    input wire clk,
    input wire rst_n,
    
    // CPU interface signals
    input wire cpu_read_req,
    input wire cpu_write_req,
    output reg cpu_ready,
    output reg cpu_busy,
    output reg cpu_data_valid,
    
    // Address inputs for page hit detection
    input wire [1:0] req_bank_addr,
    input wire [12:0] req_row_addr,
    
    // Refresh controller interface
    input wire refresh_pending,
    output reg refresh_active,
    output reg refresh_ack,
    
    // Timing generator interface
    input wire timing_done,
    output reg [2:0] timing_select,
    output reg load_timing,
    output reg count_enable,
    
    // Command generator interface
    output reg [3:0] current_state,
    output reg cmd_activate,
    output reg cmd_read,
    output reg cmd_write,
    output reg cmd_precharge,
    output reg cmd_refresh,
    
    // Address decoder interface
    output reg latch_address,
    
    // Data path control
    output reg capture_read_data
);

    // ========================================================================
    // State Definitions
    // ========================================================================
    localparam [3:0]
        STATE_IDLE        = `STATE_IDLE,
        STATE_ACTIVATE    = `STATE_ACTIVATE,
        STATE_RCD_WAIT    = `STATE_RCD_WAIT,
        STATE_READ_CAS    = `STATE_READ_CAS,
        STATE_READ_WAIT   = `STATE_READ_WAIT,
        STATE_READ_DATA   = `STATE_READ_DATA,
        STATE_WRITE_CAS   = `STATE_WRITE_CAS,
        STATE_WRITE_DATA  = `STATE_WRITE_DATA,
        STATE_PRECHARGE   = `STATE_PRECHARGE,
        STATE_REFRESH     = `STATE_REFRESH;
    
    // ========================================================================
    // Internal Registers
    // ========================================================================
    reg [3:0] next_state;
    reg operation_is_read;
    reg operation_is_write;
    
    // --- Open Row Tracking (Page Hit/Miss Detection) ---
    reg row_open;              // 1 = A row is currently open in a bank
    reg [1:0] active_bank;     // The bank with an open row
    reg [12:0] active_row;     // The row currently open
    reg miss_req;              // 1 = Precharging due to page miss
    
    // Timing select constants
    localparam SEL_T_RCD = 3'd0;
    localparam SEL_T_RP  = 3'd1;
    localparam SEL_T_CAS = 3'd2;
    localparam SEL_T_REF = 3'd3;
    localparam SEL_SINGLE = 3'd7;
    
    // ========================================================================
    // State Register
    // ========================================================================
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            current_state <= STATE_IDLE;
            row_open <= 1'b0;
            active_bank <= 2'b00;
            active_row <= 13'b0;
            miss_req <= 1'b0;
        end else begin
            current_state <= next_state;
        end
    end
    
    // ========================================================================
    // Operation Type Latching
    // ========================================================================
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            operation_is_read <= 1'b0;
            operation_is_write <= 1'b0;
        end else if (current_state == STATE_IDLE) begin
            if (cpu_read_req) begin
                operation_is_read <= 1'b1;
                operation_is_write <= 1'b0;
            end else if (cpu_write_req) begin
                operation_is_read <= 1'b0;
                operation_is_write <= 1'b1;
            end
        end
    end
    
    // ========================================================================
    // Open Row Tracking Logic
    // ========================================================================
    // Track which bank and row is currently active for page hit detection
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            row_open <= 1'b0;
            active_bank <= 2'b00;
            active_row <= 13'b0;
            miss_req <= 1'b0;
        end else begin
            case (current_state)
                STATE_IDLE: begin
                    // Detect page miss scenario
                    if ((cpu_read_req || cpu_write_req) && row_open) begin
                        if ((req_bank_addr != active_bank) || (req_row_addr != active_row)) begin
                            miss_req <= 1'b1;  // Mark as page miss
                        end
                    end else begin
                        miss_req <= 1'b0;
                    end
                end
                
                STATE_ACTIVATE: begin
                    // Mark row as open when ACTIVATE command is issued
                    row_open <= 1'b1;
                    active_bank <= req_bank_addr;
                    active_row <= req_row_addr;
                    miss_req <= 1'b0;
                end
                
                STATE_PRECHARGE: begin
                    // After precharge completes, mark row as closed
                    if (timing_done) begin
                        row_open <= 1'b0;
                        miss_req <= 1'b0;
                    end
                end
                
                STATE_REFRESH: begin
                    // Refresh closes all rows
                    row_open <= 1'b0;
                end
                
                default: begin
                    // Maintain current state
                end
            endcase
        end
    end
    
    // ========================================================================
    // Next State Logic
    // ========================================================================
    always @(*) begin
        // Default: stay in current state
        next_state = current_state;
        
        case (current_state)
            STATE_IDLE: begin
                // Priority 1: Refresh (must close open row first)
                if (refresh_pending) begin
                    if (row_open) begin
                        next_state = STATE_PRECHARGE;  // Close row before refresh
                    end else begin
                        next_state = STATE_REFRESH;
                    end
                end 
                // Priority 2: CPU Read/Write requests
                else if (cpu_read_req || cpu_write_req) begin
                    // Scenario A: Page Hit (same bank and row already open)
                    if (row_open && (req_bank_addr == active_bank) && (req_row_addr == active_row)) begin
                        // Skip ACTIVATE, go directly to read/write
                        if (cpu_read_req) begin
                            next_state = STATE_READ_CAS;
                        end else begin
                            next_state = STATE_WRITE_CAS;
                        end
                    end
                    // Scenario B: Page Miss (different row or bank open)
                    else if (row_open) begin
                        next_state = STATE_PRECHARGE;  // Close old row first
                    end
                    // Scenario C: Cold Start (no row open)
                    else begin
                        next_state = STATE_ACTIVATE;
                    end
                end
            end
            
            STATE_ACTIVATE: begin
                if (timing_done) begin
                    next_state = STATE_RCD_WAIT;
                end
            end
            
            STATE_RCD_WAIT: begin
                if (timing_done) begin
                    if (operation_is_read) begin
                        next_state = STATE_READ_CAS;
                    end else if (operation_is_write) begin
                        next_state = STATE_WRITE_CAS;
                    end
                end
            end
            
            STATE_READ_CAS: begin
                if (timing_done) begin
                    next_state = STATE_READ_WAIT;
                end
            end
            
            STATE_READ_WAIT: begin
                if (timing_done) begin
                    next_state = STATE_READ_DATA;
                end
            end
            
            STATE_READ_DATA: begin
                // Return to IDLE, keep row open for potential page hit
                next_state = STATE_IDLE;
            end
            
            STATE_WRITE_CAS: begin
                if (timing_done) begin
                    next_state = STATE_WRITE_DATA;
                end
            end
            
            STATE_WRITE_DATA: begin
                if (timing_done) begin
                    // Return to IDLE, keep row open for potential page hit
                    next_state = STATE_IDLE;
                end
            end
            
            STATE_PRECHARGE: begin
                if (timing_done) begin
                    // Determine next state based on why we precharged
                    if (refresh_pending) begin
                        next_state = STATE_REFRESH;  // Go to refresh
                    end else if (cpu_read_req || cpu_write_req) begin
                        next_state = STATE_ACTIVATE;  // Open new row for pending operation
                    end else begin
                        next_state = STATE_IDLE;
                    end
                end
            end
            
            STATE_REFRESH: begin
                if (timing_done) begin
                    next_state = STATE_IDLE;
                end
            end
            
            default: next_state = STATE_IDLE;
        endcase
    end
    
    // ========================================================================
    // Output Logic
    // ========================================================================
    always @(*) begin
        // Default outputs
        cpu_ready = 1'b0;
        cpu_busy = 1'b0;
        cpu_data_valid = 1'b0;
        refresh_active = 1'b0;
        refresh_ack = 1'b0;
        latch_address = 1'b0;
        capture_read_data = 1'b0;
        
        // Command outputs (default: all inactive)
        cmd_activate = 1'b0;
        cmd_read = 1'b0;
        cmd_write = 1'b0;
        cmd_precharge = 1'b0;
        cmd_refresh = 1'b0;
        
        // Timing control
        load_timing = 1'b0;
        count_enable = 1'b1;  // Always enable counting
        timing_select = SEL_SINGLE;
        
        case (current_state)
            STATE_IDLE: begin
                cpu_ready = 1'b1;
                cpu_busy = 1'b0;
                
                // Latch address when request arrives
                if (cpu_read_req || cpu_write_req) begin
                    latch_address = 1'b1;
                end
            end
            
            STATE_ACTIVATE: begin
                cpu_busy = 1'b1;
                cmd_activate = 1'b1;
                
                // Load single cycle timing on entry
                if (current_state != next_state) begin
                    load_timing = 1'b1;
                    timing_select = SEL_SINGLE;
                end
            end
            
            STATE_RCD_WAIT: begin
                cpu_busy = 1'b1;
                
                // Load tRCD timing on entry
                if (current_state != next_state) begin
                    load_timing = 1'b1;
                    timing_select = SEL_T_RCD;
                end
            end
            
            STATE_READ_CAS: begin
                cpu_busy = 1'b1;
                cmd_read = 1'b1;
                
                // Load single cycle timing
                if (current_state != next_state) begin
                    load_timing = 1'b1;
                    timing_select = SEL_SINGLE;
                end
            end
            
            STATE_READ_WAIT: begin
                cpu_busy = 1'b1;
                
                // Load tCAS timing on entry
                if (current_state != next_state) begin
                    load_timing = 1'b1;
                    timing_select = SEL_T_CAS;
                end
            end
            
            STATE_READ_DATA: begin
                cpu_busy = 1'b1;
                cpu_data_valid = 1'b1;
                capture_read_data = 1'b1;
            end
            
            STATE_WRITE_CAS: begin
                cpu_busy = 1'b1;
                cmd_write = 1'b1;
                
                // Load single cycle timing
                if (current_state != next_state) begin
                    load_timing = 1'b1;
                    timing_select = SEL_SINGLE;
                end
            end
            
            STATE_WRITE_DATA: begin
                cpu_busy = 1'b1;
                
                // Load write data hold time (2 cycles)
                if (current_state != next_state) begin
                    load_timing = 1'b1;
                    timing_select = SEL_T_CAS;  // Reuse CAS timing for write
                end
            end
            
            STATE_PRECHARGE: begin
                cpu_busy = 1'b1;
                cmd_precharge = 1'b1;
                
                // Load tRP timing on entry
                if (current_state != next_state) begin
                    load_timing = 1'b1;
                    timing_select = SEL_T_RP;
                end
            end
            
            STATE_REFRESH: begin
                cpu_busy = 1'b1;
                refresh_active = 1'b1;
                cmd_refresh = 1'b1;
                
                // Acknowledge refresh at end of cycle
                if (timing_done) begin
                    refresh_ack = 1'b1;
                end
                
                // Load refresh timing on entry
                if (current_state != next_state) begin
                    load_timing = 1'b1;
                    timing_select = SEL_T_REF;
                end
            end
            
            default: begin
                cpu_ready = 1'b0;
                cpu_busy = 1'b0;
            end
        endcase
    end

endmodule
