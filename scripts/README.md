# Simulation Scripts

This directory contains scripts for compiling and running the DRAM controller simulation.

## Available Scripts

### Windows

- **`simulate.bat`** - Batch file (easiest option for Windows)
  - Double-click to run
  - No PowerShell execution policy issues
  - Recommended for most users

- **`simulate.ps1`** - PowerShell script
  - More advanced features
  - Requires execution policy: `Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser`

### Linux/Mac

- **`simulate.sh`** - Bash script
  - Make executable: `chmod +x simulate.sh`
  - Run with: `./simulate.sh`

## Usage

### Windows
```cmd
cd scripts
simulate.bat
```

### Linux/Mac
```bash
cd scripts
chmod +x simulate.sh
./simulate.sh
```

## What the Scripts Do

1. **Compile** all RTL and testbench files using Icarus Verilog
2. **Run** the simulation
3. **Generate** VCD waveform file
4. **Optionally** open GTKWave to view waveforms

## Output Location

All simulation outputs are placed in:
```
sim_output/
├── dram_controller_sim.vvp    # Compiled simulation
└── dram_controller.vcd         # Waveform data
```

## Prerequisites

- **Icarus Verilog** (iverilog, vvp)
  - Windows: https://bleyer.org/icarus/
  - Linux: `sudo apt-get install iverilog`
  - Mac: `brew install icarus-verilog`

- **GTKWave** (optional, for waveform viewing)
  - Included with Icarus Verilog on Windows
  - Linux: `sudo apt-get install gtkwave`
  - Mac: `brew install gtkwave`

## Troubleshooting

### Windows PowerShell Execution Policy

If you get an execution policy error:
```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

Or just use `simulate.bat` instead.

### Tool Not Found

Make sure Icarus Verilog is in your PATH:
- Windows: Add `C:\iverilog\bin` to PATH
- Linux/Mac: Tools should be in PATH after installation

### Compilation Errors

Check that all source files exist:
- rtl/utils/
- rtl/core/
- rtl/dram_controller_top.v
- tb/

## Customization

To modify tool paths (Windows):
- Edit `simulate.ps1`
- Update `$IverilogPath`, `$VvpPath`, `$GtkwavePath` variables
