// ============================================================================
// Refresh Controller Module
// ============================================================================
// Module: refresh_controller
//
// Purpose:
//   Manages periodic DRAM refresh cycles to maintain data integrity.
//   DRAM cells lose charge over time and require periodic refresh operations.
//
// Responsibilities:
//   - Count clock cycles and generate refresh requests at configured intervals
//   - Track which row needs to be refreshed next
//   - Provide refresh status signals to main controller
//   - Clear refresh pending flag when refresh completes
//
// Design Pattern: Counter-based periodic event generator
// ============================================================================

`ifndef DRAM_PKG_VH
    `include "dram_pkg.vh"
`endif

module refresh_controller #(
    parameter REFRESH_INTERVAL = `REFRESH_INTERVAL_DEFAULT,  // Cycles between refreshes
    parameter REFRESH_ROWS = `REFRESH_ROWS_DEFAULT,          // Total rows to refresh
    parameter ROW_ADDR_WIDTH = `ROW_ADDR_WIDTH_DEFAULT
)(
    // Clock and reset
    input wire clk,
    input wire rst_n,
    
    // Control inputs
    input wire refresh_ack,     // Acknowledge from FSM when refresh completes
    
    // Status outputs
    output reg refresh_pending,                    // Refresh request pending
    output reg [ROW_ADDR_WIDTH-1:0] refresh_row    // Row to refresh
);

    // ========================================================================
    // Internal Registers
    // ========================================================================
    
    // Refresh interval timer - counts cycles until next refresh needed
    reg [15:0] refresh_timer;
    
    // Row counter - cycles through all rows that need refresh
    reg [ROW_ADDR_WIDTH-1:0] refresh_row_counter;
    
    // ========================================================================
    // Refresh Timing Logic
    // ========================================================================
    // Periodically set refresh_pending flag based on REFRESH_INTERVAL
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            refresh_timer <= 16'd0;
            refresh_pending <= 1'b0;
        end else begin
            // Increment timer each clock cycle
            if (refresh_timer >= REFRESH_INTERVAL - 1) begin
                refresh_timer <= 16'd0;
                refresh_pending <= 1'b1;  // Request refresh
            end else begin
                refresh_timer <= refresh_timer + 16'd1;
            end
            
            // Clear refresh request when acknowledged by FSM
            if (refresh_ack) begin
                refresh_pending <= 1'b0;
            end
        end
    end
    
    // ========================================================================
    // Row Counter Logic
    // ========================================================================
    // Cycle through all rows sequentially for distributed refresh
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            refresh_row_counter <= {ROW_ADDR_WIDTH{1'b0}};
        end else if (refresh_ack) begin
            // Move to next row after refresh completes
            if (refresh_row_counter >= REFRESH_ROWS - 1) begin
                refresh_row_counter <= {ROW_ADDR_WIDTH{1'b0}};  // Wrap around
            end else begin
                refresh_row_counter <= refresh_row_counter + 1'b1;
            end
        end
    end
    
    // ========================================================================
    // Output Assignment
    // ========================================================================
    
    always @(*) begin
        refresh_row = refresh_row_counter;
    end

endmodule
