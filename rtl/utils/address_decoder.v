// ============================================================================
// Address Decoder Module
// ============================================================================
// Module: address_decoder
// 
// Purpose:
//   Decomposes a linear CPU address into row and column components required
//   for DRAM access. Implements address translation logic with configurable
//   row and column widths.
//
// Responsibilities:
//   - Split CPU address into row address (upper bits) and column address (lower bits)
//   - Latch addresses when operation is requested
//   - Provide stable address outputs during DRAM operations
//
// Design Pattern: Pure combinational logic with registered outputs
// ============================================================================

`ifndef DRAM_PKG_VH
    `include "dram_pkg.vh"
`endif

module address_decoder #(
    parameter ROW_ADDR_WIDTH = `ROW_ADDR_WIDTH_DEFAULT,
    parameter COL_ADDR_WIDTH = `COL_ADDR_WIDTH_DEFAULT
)(
    // Clock and reset
    input wire clk,
    input wire rst_n,
    
    // Input: Full CPU address
    input wire [ROW_ADDR_WIDTH+COL_ADDR_WIDTH-1:0] cpu_addr,
    
    // Control: Latch signal
    input wire latch_enable,    // When high, latch current address
    
    // Outputs: Decomposed addresses
    output wire [ROW_ADDR_WIDTH-1:0] row_addr,      // Combinational output
    output wire [COL_ADDR_WIDTH-1:0] col_addr,      // Combinational output
    output reg  [ROW_ADDR_WIDTH-1:0] row_addr_reg,  // Registered (latched) output
    output reg  [COL_ADDR_WIDTH-1:0] col_addr_reg   // Registered (latched) output
);

    // ========================================================================
    // Address Decomposition Logic
    // ========================================================================
    // Row address: Upper bits of CPU address
    // Column address: Lower bits of CPU address
    //
    // Example for 22-bit address (13-bit row + 9-bit col):
    //   cpu_addr[21:9]  -> row_addr (13 bits)
    //   cpu_addr[8:0]   -> col_addr (9 bits)
    
    assign row_addr = cpu_addr[ROW_ADDR_WIDTH+COL_ADDR_WIDTH-1 : COL_ADDR_WIDTH];
    assign col_addr = cpu_addr[COL_ADDR_WIDTH-1 : 0];
    
    // ========================================================================
    // Address Latching
    // ========================================================================
    // Latch addresses when latch_enable is asserted
    // This ensures stable addresses throughout the DRAM access cycle
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            row_addr_reg <= {ROW_ADDR_WIDTH{1'b0}};
            col_addr_reg <= {COL_ADDR_WIDTH{1'b0}};
        end else if (latch_enable) begin
            row_addr_reg <= row_addr;
            col_addr_reg <= col_addr;
        end
    end

endmodule
