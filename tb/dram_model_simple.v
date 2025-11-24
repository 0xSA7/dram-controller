// ============================================================================
// Simple DRAM Model for Simulation
// ============================================================================
// Module: dram_model_simple
//
// Purpose:
//   Behavioral DRAM model for testbench use. Provides basic read/write
//   functionality without detailed timing simulation.
//
// Responsibilities:
//   - Respond to DRAM commands (activate, read, write, precharge)
//   - Store data in internal memory array
//   - Drive data bus during read operations
//   - Accept data during write operations
//
// Note: This is a simplified model for functional testing only
// ============================================================================

module dram_model_simple #(
    parameter ROW_ADDR_WIDTH = 13,
    parameter COL_ADDR_WIDTH = 9,
    parameter DATA_WIDTH = 16,
    parameter MEM_SIZE = 1024  // Size of simulated memory
)(
    input wire clk,
    input wire rst_n,
    
    // DRAM control signals
    input wire [ROW_ADDR_WIDTH-1:0] dram_addr,
    inout wire [DATA_WIDTH-1:0] dram_dq,
    input wire dram_ras_n,
    input wire dram_cas_n,
    input wire dram_we_n,
    input wire dram_cs_n,
    input wire dram_cke
);

    // ========================================================================
    // Internal Memory Storage
    // ========================================================================
    reg [DATA_WIDTH-1:0] memory [0:MEM_SIZE-1];
    
    // ========================================================================
    // Internal State
    // ========================================================================
    reg [ROW_ADDR_WIDTH-1:0] active_row;
    reg row_active;
    reg read_pending;
    reg [DATA_WIDTH-1:0] read_data;
    integer i;
    
    // ========================================================================
    // Initialization
    // ========================================================================
    initial begin
        // Initialize memory with pattern
        for (i = 0; i < MEM_SIZE; i = i + 1) begin
            memory[i] = i[DATA_WIDTH-1:0] ^ 16'hABCD;
        end
        active_row = 0;
        row_active = 0;
        read_pending = 0;
        read_data = 0;
    end
    
    // ========================================================================
    // Command Decoder
    // ========================================================================
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            active_row <= 0;
            row_active <= 0;
            read_pending <= 0;
            read_data <= 0;
        end else if (dram_cke && !dram_cs_n) begin
            
            // ACTIVATE: RAS=0, CAS=1, WE=1
            if (!dram_ras_n && dram_cas_n && dram_we_n) begin
                active_row <= dram_addr;
                row_active <= 1'b1;
                $display("[DRAM Model] Time %0t: ACTIVATE - Row=%h", $time, dram_addr);
            end
            
            // READ: RAS=1, CAS=0, WE=1
            else if (dram_ras_n && !dram_cas_n && dram_we_n && row_active) begin
                read_pending <= 1'b1;
                // Calculate address from row + column
                read_data <= memory[(active_row[9:0] + dram_addr[COL_ADDR_WIDTH-1:0]) % MEM_SIZE];
                $display("[DRAM Model] Time %0t: READ - Col=%h, Data=%h", 
                         $time, dram_addr[COL_ADDR_WIDTH-1:0], 
                         memory[(active_row[9:0] + dram_addr[COL_ADDR_WIDTH-1:0]) % MEM_SIZE]);
            end
            
            // WRITE: RAS=1, CAS=0, WE=0
            else if (dram_ras_n && !dram_cas_n && !dram_we_n && row_active) begin
                memory[(active_row[9:0] + dram_addr[COL_ADDR_WIDTH-1:0]) % MEM_SIZE] <= dram_dq;
                $display("[DRAM Model] Time %0t: WRITE - Col=%h, Data=%h", 
                         $time, dram_addr[COL_ADDR_WIDTH-1:0], dram_dq);
            end
            
            // PRECHARGE: RAS=0, CAS=1, WE=0
            else if (!dram_ras_n && dram_cas_n && !dram_we_n) begin
                row_active <= 1'b0;
                read_pending <= 1'b0;
                $display("[DRAM Model] Time %0t: PRECHARGE", $time);
            end
            
            // AUTO-REFRESH: RAS=0, CAS=0, WE=1
            else if (!dram_ras_n && !dram_cas_n && dram_we_n) begin
                row_active <= 1'b0;
                $display("[DRAM Model] Time %0t: AUTO-REFRESH", $time);
            end
        end
    end
    
    // ========================================================================
    // Data Bus Driver (for reads)
    // ========================================================================
    // Drive data bus when read is pending (simulates CAS latency)
    assign dram_dq = (read_pending && !dram_we_n) ? {DATA_WIDTH{1'bz}} : 
                     (read_pending) ? read_data : {DATA_WIDTH{1'bz}};

endmodule
