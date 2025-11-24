// ============================================================================
// Timing Generator Module
// ============================================================================
// Module: timing_generator
//
// Purpose:
//   Generates precise timing delays required for DRAM operations.
//   DRAM requires specific timing constraints (tRCD, tRP, tCAS, etc.) to be met.
//
// Responsibilities:
//   - Load timing values based on current operation
//   - Count down timing delays
//   - Signal when timing requirements are met
//   - Support multiple timing parameters for different DRAM operations
//
// Design Pattern: Configurable down-counter with multiplexed load values
// ============================================================================

`ifndef DRAM_PKG_VH
    `include "dram_pkg.vh"
`endif

module timing_generator #(
    parameter T_RCD = `T_RCD_DEFAULT,   // RAS to CAS delay
    parameter T_RP  = `T_RP_DEFAULT,    // Row precharge time
    parameter T_RAS = `T_RAS_DEFAULT,   // Row active time
    parameter T_CAS = `T_CAS_DEFAULT,   // CAS latency
    parameter T_RC  = `T_RC_DEFAULT,    // Row cycle time
    parameter T_REF = `T_REF_DEFAULT    // Refresh cycle time
)(
    // Clock and reset
    input wire clk,
    input wire rst_n,
    
    // Control inputs
    input wire [2:0] timing_select,   // Select which timing parameter to load
    input wire load_timing,           // Load selected timing value
    input wire count_enable,          // Enable counting
    
    // Status output
    output wire timing_done,          // High when counter reaches zero
    output wire [7:0] counter_value   // Current counter value (for debug)
);

    // ========================================================================
    // Timing Select Encoding
    // ========================================================================
    localparam SEL_T_RCD = 3'd0;
    localparam SEL_T_RP  = 3'd1;
    localparam SEL_T_CAS = 3'd2;
    localparam SEL_T_REF = 3'd3;
    localparam SEL_T_RAS = 3'd4;
    localparam SEL_SINGLE = 3'd7;  // Single cycle delay
    
    // ========================================================================
    // Internal Counter
    // ========================================================================
    reg [7:0] timing_counter;
    
    // ========================================================================
    // Timing Value Multiplexer
    // ========================================================================
    // Select appropriate timing value based on timing_select input
    
    reg [7:0] selected_timing;
    
    always @(*) begin
        case (timing_select)
            SEL_T_RCD:    selected_timing = T_RCD;
            SEL_T_RP:     selected_timing = T_RP;
            SEL_T_CAS:    selected_timing = T_CAS;
            SEL_T_REF:    selected_timing = T_REF;
            SEL_T_RAS:    selected_timing = T_RAS;
            SEL_SINGLE:   selected_timing = 8'd1;
            default:      selected_timing = 8'd0;
        endcase
    end
    
    // ========================================================================
    // Counter Logic
    // ========================================================================
    // Load counter with selected timing value or count down
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            timing_counter <= 8'd0;
        end else begin
            if (load_timing) begin
                // Load selected timing value
                timing_counter <= selected_timing;
            end else if (count_enable && timing_counter > 8'd0) begin
                // Count down when enabled and not zero
                timing_counter <= timing_counter - 8'd1;
            end
        end
    end
    
    // ========================================================================
    // Output Logic
    // ========================================================================
    
    // Timing is done when counter reaches zero
    assign timing_done = (timing_counter == 8'd0);
    
    // Expose counter value for debugging/monitoring
    assign counter_value = timing_counter;

endmodule
