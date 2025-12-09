// ============================================================================
// DRAM Controller Top-Level Module
// ============================================================================
// Module: dram_controller_top
//
// Purpose:
//   Top-level integration module that connects all DRAM controller submodules.
//   Provides a clean interface to CPU and DRAM while maintaining modular
//   internal architecture.
//
// Architecture:
//   - Address Decoder: Splits CPU address into row/column
//   - Refresh Controller: Manages periodic DRAM refresh
//   - Timing Generator: Provides precise timing delays
//   - FSM: Main control state machine
//   - Command Generator: Generates DRAM control signals
//
// Design Pattern: Hierarchical modular design with clear interfaces
// ============================================================================

`ifndef DRAM_PKG_VH
    `include "dram_pkg.vh"
`endif

module dram_controller_top #(
    // Address and data configuration
    parameter BANK_ADDR_WIDTH = 2,  // 2-bit bank address (4 banks)
    parameter ROW_ADDR_WIDTH = `ROW_ADDR_WIDTH_DEFAULT,
    parameter COL_ADDR_WIDTH = `COL_ADDR_WIDTH_DEFAULT,
    parameter DATA_WIDTH = `DATA_WIDTH_DEFAULT,
    
    // DRAM timing parameters (in clock cycles)
    parameter T_RCD = `T_RCD_DEFAULT,
    parameter T_RP = `T_RP_DEFAULT,
    parameter T_RAS = `T_RAS_DEFAULT,
    parameter T_CAS = `T_CAS_DEFAULT,
    parameter T_RC = `T_RC_DEFAULT,
    parameter T_REF = `T_REF_DEFAULT,
    
    // Refresh configuration
    parameter REFRESH_INTERVAL = `REFRESH_INTERVAL_DEFAULT,
    parameter REFRESH_ROWS = `REFRESH_ROWS_DEFAULT
)(
    // ========================================================================
    // System Interface
    // ========================================================================
    input wire clk,
    input wire rst_n,
    
    // ========================================================================
    // CPU Interface
    // ========================================================================
    input wire [BANK_ADDR_WIDTH+ROW_ADDR_WIDTH+COL_ADDR_WIDTH-1:0] cpu_addr,
    input wire [DATA_WIDTH-1:0] cpu_data_in,
    output wire [DATA_WIDTH-1:0] cpu_data_out,
    input wire cpu_read_req,
    input wire cpu_write_req,
    output wire cpu_ready,
    output wire cpu_busy,
    output wire cpu_data_valid,
    output wire cpu_refresh_active,
    
    // ========================================================================
    // DRAM Interface
    // ========================================================================
    output wire [1:0] dram_ba,
    output wire [ROW_ADDR_WIDTH-1:0] dram_addr,
    inout wire [DATA_WIDTH-1:0] dram_dq,
    output wire dram_ras_n,
    output wire dram_cas_n,
    output wire dram_we_n,
    output wire dram_cs_n,
    output wire dram_cke
);

    // ========================================================================
    // Internal Wiring Between Modules
    // ========================================================================
    
    // Address decoder outputs
    wire [1:0] bank_addr;
    wire [ROW_ADDR_WIDTH-1:0] row_addr;
    wire [COL_ADDR_WIDTH-1:0] col_addr;
    wire [1:0] bank_addr_latched;
    wire [ROW_ADDR_WIDTH-1:0] row_addr_latched;
    wire [COL_ADDR_WIDTH-1:0] col_addr_latched;
    
    // Refresh controller outputs
    wire refresh_pending;
    wire [ROW_ADDR_WIDTH-1:0] refresh_row;
    
    // Timing generator outputs
    wire timing_done;
    wire [7:0] timing_counter_value;
    
    // FSM control signals
    wire [3:0] fsm_state;
    wire latch_address;
    wire refresh_ack;
    wire capture_read_data;
    wire [2:0] timing_select;
    wire load_timing;
    wire count_enable;
    wire cmd_activate;
    wire cmd_read;
    wire cmd_write;
    wire cmd_precharge;
    wire cmd_refresh;
    
    // Command generator outputs
    wire dq_output_enable;
    wire [DATA_WIDTH-1:0] dq_out;
    
    // CPU data output register
    reg [DATA_WIDTH-1:0] cpu_data_out_reg;
    
    // ========================================================================
    // Module Instantiation: Address Decoder
    // ========================================================================
    address_decoder #(
        .BANK_ADDR_WIDTH(BANK_ADDR_WIDTH),
        .ROW_ADDR_WIDTH(ROW_ADDR_WIDTH),
        .COL_ADDR_WIDTH(COL_ADDR_WIDTH)
    ) u_address_decoder (
        .clk(clk),
        .rst_n(rst_n),
        .cpu_addr(cpu_addr),
        .latch_enable(latch_address),
        .bank_addr(bank_addr),
        .row_addr(row_addr),
        .col_addr(col_addr),
        .bank_addr_reg(bank_addr_latched),
        .row_addr_reg(row_addr_latched),
        .col_addr_reg(col_addr_latched)
    );
    
    // ========================================================================
    // Module Instantiation: Refresh Controller
    // ========================================================================
    refresh_controller #(
        .REFRESH_INTERVAL(REFRESH_INTERVAL),
        .REFRESH_ROWS(REFRESH_ROWS),
        .ROW_ADDR_WIDTH(ROW_ADDR_WIDTH)
    ) u_refresh_controller (
        .clk(clk),
        .rst_n(rst_n),
        .refresh_ack(refresh_ack),
        .refresh_pending(refresh_pending),
        .refresh_row(refresh_row)
    );
    
    // ========================================================================
    // Module Instantiation: Timing Generator
    // ========================================================================
    timing_generator #(
        .T_RCD(T_RCD),
        .T_RP(T_RP),
        .T_RAS(T_RAS),
        .T_CAS(T_CAS),
        .T_RC(T_RC),
        .T_REF(T_REF)
    ) u_timing_generator (
        .clk(clk),
        .rst_n(rst_n),
        .timing_select(timing_select),
        .load_timing(load_timing),
        .count_enable(count_enable),
        .timing_done(timing_done),
        .counter_value(timing_counter_value)
    );
    
    // ========================================================================
    // Module Instantiation: DRAM FSM (Main Controller)
    // ========================================================================
    dram_fsm #(
        .T_RCD(T_RCD),
        .T_RP(T_RP),
        .T_CAS(T_CAS),
        .T_REF(T_REF)
    ) u_dram_fsm (
        .clk(clk),
        .rst_n(rst_n),
        // CPU interface
        .cpu_read_req(cpu_read_req),
        .cpu_write_req(cpu_write_req),
        .cpu_ready(cpu_ready),
        .cpu_busy(cpu_busy),
        .cpu_data_valid(cpu_data_valid),
        // Address inputs for page hit detection
        .req_bank_addr(bank_addr),
        .req_row_addr(row_addr),
        // Refresh interface
        .refresh_pending(refresh_pending),
        .refresh_active(cpu_refresh_active),
        .refresh_ack(refresh_ack),
        // Timing interface
        .timing_done(timing_done),
        .timing_select(timing_select),
        .load_timing(load_timing),
        .count_enable(count_enable),
        // Command outputs
        .current_state(fsm_state),
        .cmd_activate(cmd_activate),
        .cmd_read(cmd_read),
        .cmd_write(cmd_write),
        .cmd_precharge(cmd_precharge),
        .cmd_refresh(cmd_refresh),
        // Control outputs
        .latch_address(latch_address),
        .capture_read_data(capture_read_data)
    );
    
    // ========================================================================
    // Module Instantiation: DRAM Command Generator
    // ========================================================================
    dram_command_generator #(
        .ROW_ADDR_WIDTH(ROW_ADDR_WIDTH),
        .COL_ADDR_WIDTH(COL_ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH)
    ) u_command_generator (
        .clk(clk),
        .rst_n(rst_n),
        // FSM commands
        .fsm_state(fsm_state),
        .cmd_activate(cmd_activate),
        .cmd_read(cmd_read),
        .cmd_write(cmd_write),
        .cmd_precharge(cmd_precharge),
        .cmd_refresh(cmd_refresh),
        // Address inputs
        .bank_addr(bank_addr_latched),
        .row_addr(row_addr_latched),
        .col_addr(col_addr_latched),
        // Write data
        .write_data(cpu_data_in),
        .write_enable(cmd_write),
        // DRAM outputs
        .dram_ba(dram_ba),
        .dram_addr(dram_addr),
        .dram_ras_n(dram_ras_n),
        .dram_cas_n(dram_cas_n),
        .dram_we_n(dram_we_n),
        .dram_cs_n(dram_cs_n),
        .dram_cke(dram_cke),
        // Data bus control
        .dq_output_enable(dq_output_enable),
        .dq_out(dq_out)
    );
    
    // ========================================================================
    // Bidirectional Data Bus Control
    // ========================================================================
    assign dram_dq = dq_output_enable ? dq_out : {DATA_WIDTH{1'bz}};
    
    // ========================================================================
    // CPU Read Data Capture
    // ========================================================================
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cpu_data_out_reg <= {DATA_WIDTH{1'b0}};
        end else if (capture_read_data) begin
            cpu_data_out_reg <= dram_dq;
        end
    end
    
    assign cpu_data_out = cpu_data_out_reg;

endmodule
