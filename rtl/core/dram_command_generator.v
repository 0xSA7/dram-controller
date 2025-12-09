// ============================================================================
// DRAM Command Generator Module
// ============================================================================
// Module: dram_command_generator
//
// Purpose:
//   Generates DRAM control signals (RAS, CAS, WE, CS, CKE) based on
//   commands from the FSM. Translates high-level commands into precise
//   DRAM signal timing patterns.
//
// Responsibilities:
//   - Generate DRAM control signals based on FSM commands
//   - Multiplex row/column addresses to DRAM address bus
//   - Control bidirectional data bus direction
//   - Implement proper signal timing and polarity
//
// Design Pattern: Command decoder with signal generation
// ============================================================================

`ifndef DRAM_PKG_VH
    `include "dram_pkg.vh"
`endif

module dram_command_generator #(
    parameter ROW_ADDR_WIDTH = `ROW_ADDR_WIDTH_DEFAULT,
    parameter COL_ADDR_WIDTH = `COL_ADDR_WIDTH_DEFAULT,
    parameter DATA_WIDTH = `DATA_WIDTH_DEFAULT
)(
    // Clock and reset
    input wire clk,
    input wire rst_n,
    
    // Command inputs from FSM
    input wire [3:0] fsm_state,
    input wire cmd_activate,
    input wire cmd_read,
    input wire cmd_write,
    input wire cmd_precharge,
    input wire cmd_refresh,
    
    // Address inputs
    input wire [1:0] bank_addr,
    input wire [ROW_ADDR_WIDTH-1:0] row_addr,
    input wire [COL_ADDR_WIDTH-1:0] col_addr,
    
    // Data path (for write operations)
    input wire [DATA_WIDTH-1:0] write_data,
    input wire write_enable,
    
    // DRAM interface outputs
    output reg [1:0] dram_ba,
    output reg [ROW_ADDR_WIDTH-1:0] dram_addr,
    output reg dram_ras_n,
    output reg dram_cas_n,
    output reg dram_we_n,
    output reg dram_cs_n,
    output reg dram_cke,
    
    // Data bus control
    output reg dq_output_enable,
    output reg [DATA_WIDTH-1:0] dq_out
);

    // ========================================================================
    // State Definitions (imported from package)
    // ========================================================================
    localparam STATE_IDLE        = `STATE_IDLE;
    localparam STATE_ACTIVATE    = `STATE_ACTIVATE;
    localparam STATE_READ_CAS    = `STATE_READ_CAS;
    localparam STATE_WRITE_CAS   = `STATE_WRITE_CAS;
    localparam STATE_WRITE_DATA  = `STATE_WRITE_DATA;
    localparam STATE_PRECHARGE   = `STATE_PRECHARGE;
    localparam STATE_REFRESH     = `STATE_REFRESH;
    
    // ========================================================================
    // Command Signal Generation
    // ========================================================================
    // Generate DRAM control signals based on commands
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // Reset all DRAM signals to inactive/safe state
            dram_ba <= 2'b00;
            dram_ras_n <= 1'b1;
            dram_cas_n <= 1'b1;
            dram_we_n <= 1'b1;
            dram_cs_n <= 1'b1;
            dram_cke <= 1'b0;
            dram_addr <= {ROW_ADDR_WIDTH{1'b0}};
            dq_output_enable <= 1'b0;
            dq_out <= {DATA_WIDTH{1'b0}};
            
        end else begin
            // Default signal values (NOP command)
            dram_ras_n <= 1'b1;
            dram_cas_n <= 1'b1;
            dram_we_n <= 1'b1;
            dram_cs_n <= 1'b0;  // Chip select always active
            dram_cke <= 1'b1;   // Clock enable always active
            dq_output_enable <= 1'b0;
            
            // ================================================================
            // Command Decoding and Signal Generation
            // ================================================================
            
            // ACTIVATE Command: RAS=0, CAS=1, WE=1
            if (cmd_activate) begin
                dram_ras_n <= 1'b0;
                dram_cas_n <= 1'b1;
                dram_we_n <= 1'b1;
                dram_ba <= bank_addr;   // Select target bank
                dram_addr <= row_addr;  // Latch row address
            end
            
            // READ Command: RAS=1, CAS=0, WE=1
            else if (cmd_read) begin
                dram_ras_n <= 1'b1;
                dram_cas_n <= 1'b0;
                dram_we_n <= 1'b1;
                dram_ba <= bank_addr;  // Select target bank
                // Column address (padded to row width)
                dram_addr <= {{(ROW_ADDR_WIDTH-COL_ADDR_WIDTH){1'b0}}, col_addr};
            end
            
            // WRITE Command: RAS=1, CAS=0, WE=0
            else if (cmd_write) begin
                dram_ras_n <= 1'b1;
                dram_cas_n <= 1'b0;
                dram_we_n <= 1'b0;
                dram_ba <= bank_addr;  // Select target bank
                // Column address (padded to row width)
                dram_addr <= {{(ROW_ADDR_WIDTH-COL_ADDR_WIDTH){1'b0}}, col_addr};
            end
            
            // PRECHARGE Command: RAS=0, CAS=1, WE=0
            else if (cmd_precharge) begin
                dram_ras_n <= 1'b0;
                dram_cas_n <= 1'b1;
                dram_we_n <= 1'b0;
                // A10=1 for precharge all banks
                dram_addr <= {1'b1, {(ROW_ADDR_WIDTH-1){1'b0}}};
            end
            
            // AUTO-REFRESH Command: RAS=0, CAS=0, WE=1
            else if (cmd_refresh) begin
                dram_ras_n <= 1'b0;
                dram_cas_n <= 1'b0;
                dram_we_n <= 1'b1;
                dram_addr <= {ROW_ADDR_WIDTH{1'b0}};
            end
            
            // ================================================================
            // Data Bus Control for Write Operations
            // ================================================================
            
            // Enable data output during write data state
            if (fsm_state == STATE_WRITE_DATA) begin
                dq_output_enable <= 1'b1;
                dq_out <= write_data;
            end
        end
    end

endmodule
