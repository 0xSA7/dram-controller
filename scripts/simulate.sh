#!/bin/bash
# ============================================================================
# DRAM Controller Simulation Script (Bash)
# ============================================================================
# Description: Compiles and simulates the DRAM controller using Icarus Verilog
# Usage: ./simulate.sh
# ============================================================================

set -e  # Exit on error

echo ""
echo "========================================"
echo "  DRAM Controller Simulation"
echo "========================================"
echo ""

# Define paths
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
RTL_PATH="$PROJECT_ROOT/rtl"
TB_PATH="$PROJECT_ROOT/tb"
OUTPUT_PATH="$PROJECT_ROOT/sim_output"

# Create output directory if it doesn't exist
if [ ! -d "$OUTPUT_PATH" ]; then
    mkdir -p "$OUTPUT_PATH"
    echo "[INFO] Created output directory: $OUTPUT_PATH"
fi

# Change to output directory
cd "$OUTPUT_PATH"

echo "[INFO] Compiling RTL and testbench files..."

# Define all source files in compilation order
SOURCE_FILES=(
    "$RTL_PATH/utils/dram_pkg.vh"
    "$RTL_PATH/utils/address_decoder.v"
    "$RTL_PATH/utils/timing_generator.v"
    "$RTL_PATH/core/refresh_controller.v"
    "$RTL_PATH/core/dram_fsm.v"
    "$RTL_PATH/core/dram_command_generator.v"
    "$RTL_PATH/dram_controller_top.v"
    "$TB_PATH/dram_model_simple.v"
    "$TB_PATH/dram_controller_tb.v"
)

# Check if all source files exist
ALL_FILES_EXIST=true
for FILE in "${SOURCE_FILES[@]}"; do
    if [ ! -f "$FILE" ]; then
        echo "[ERROR] Source file not found: $FILE"
        ALL_FILES_EXIST=false
    fi
done

if [ "$ALL_FILES_EXIST" = false ]; then
    echo ""
    echo "[ERROR] Some source files are missing. Aborting."
    exit 1
fi

# Compile with Icarus Verilog
echo "[INFO] Running iverilog compiler..."

if ! iverilog -g2012 -I "$RTL_PATH/utils" -o dram_controller_sim.vvp "${SOURCE_FILES[@]}"; then
    echo ""
    echo "[ERROR] Compilation failed!"
    echo ""
    echo "Make sure Icarus Verilog is installed."
    echo "Install: sudo apt-get install iverilog  (Ubuntu/Debian)"
    echo "         brew install icarus-verilog    (macOS)"
    exit 1
fi

echo "[SUCCESS] Compilation complete!"
echo ""
echo "[INFO] Running simulation..."
echo "----------------------------------------"

# Run simulation
if ! vvp dram_controller_sim.vvp; then
    echo ""
    echo "[ERROR] Simulation failed!"
    exit 1
fi

echo "----------------------------------------"
echo ""

# Check if VCD file was generated
if [ -f "dram_controller.vcd" ]; then
    echo "[SUCCESS] VCD waveform file generated: dram_controller.vcd"
    echo ""
    
    # Check if GTKWave is available
    if command -v gtkwave &> /dev/null; then
        read -p "Open waveforms in GTKWave? (y/n): " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            echo "[INFO] Launching GTKWave..."
            gtkwave dram_controller.vcd &
        fi
    else
        echo "To view waveforms, run:"
        echo "  gtkwave $OUTPUT_PATH/dram_controller.vcd"
    fi
else
    echo "[WARNING] VCD file not generated"
fi

echo ""
echo "========================================"
echo "  Simulation Complete"
echo "========================================"
echo ""

# Return to project root
cd "$PROJECT_ROOT"
