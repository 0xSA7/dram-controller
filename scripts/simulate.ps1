# ============================================================================
# DRAM Controller Simulation Script (PowerShell)
# ============================================================================
# Description: Compiles and simulates the DRAM controller using Icarus Verilog
# Usage: .\simulate.ps1
# ============================================================================

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  DRAM Controller Simulation" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Set error action preference
$ErrorActionPreference = "Stop"

# Define paths
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$RtlPath = Join-Path $ProjectRoot "rtl"
$TbPath = Join-Path $ProjectRoot "tb"
$OutputPath = Join-Path $ProjectRoot "sim_output"

# Create output directory if it doesn't exist
if (-not (Test-Path $OutputPath)) {
    New-Item -ItemType Directory -Path $OutputPath | Out-Null
    Write-Host "[INFO] Created output directory: $OutputPath" -ForegroundColor Green
}

# Change to output directory
Set-Location $OutputPath

Write-Host "[INFO] Compiling RTL and testbench files..." -ForegroundColor Yellow

# Define all source files in compilation order
$SourceFiles = @(
    "$RtlPath\utils\dram_pkg.vh",
    "$RtlPath\utils\address_decoder.v",
    "$RtlPath\utils\timing_generator.v",
    "$RtlPath\core\refresh_controller.v",
    "$RtlPath\core\dram_fsm.v",
    "$RtlPath\core\dram_command_generator.v",
    "$RtlPath\dram_controller_top.v",
    "$TbPath\dram_model_simple.v",
    "$TbPath\dram_controller_tb.v"
)

# Check if all source files exist
$AllFilesExist = $true
foreach ($File in $SourceFiles) {
    if (-not (Test-Path $File)) {
        Write-Host "[ERROR] Source file not found: $File" -ForegroundColor Red
        $AllFilesExist = $false
    }
}

if (-not $AllFilesExist) {
    Write-Host ""
    Write-Host "[ERROR] Some source files are missing. Aborting." -ForegroundColor Red
    exit 1
}

# Define tool paths
$IverilogPath = "C:\iverilog\bin\iverilog.exe"
$VvpPath = "C:\iverilog\bin\vvp.exe"
$GtkwavePath = "C:\iverilog\gtkwave\bin\gtkwave.exe"

# Compile with Icarus Verilog
try {
    Write-Host "[INFO] Running iverilog compiler..." -ForegroundColor Yellow
    
    $CompileArgs = @("-g2012", "-I", "$RtlPath\utils", "-o", "dram_controller_sim.vvp") + $SourceFiles
    
    & $IverilogPath @CompileArgs
    
    if ($LASTEXITCODE -ne 0) {
        throw "Compilation failed with exit code $LASTEXITCODE"
    }
    
    Write-Host "[SUCCESS] Compilation complete!" -ForegroundColor Green
    
} catch {
    Write-Host ""
    Write-Host "[ERROR] Compilation failed: $_" -ForegroundColor Red
    Write-Host ""
    Write-Host "Make sure Icarus Verilog is installed at: $IverilogPath" -ForegroundColor Yellow
    Write-Host "Download from: https://bleyer.org/icarus/" -ForegroundColor Yellow
    exit 1
}

Write-Host ""
Write-Host "[INFO] Running simulation..." -ForegroundColor Yellow
Write-Host "----------------------------------------" -ForegroundColor Gray

# Run simulation
try {
    & $VvpPath dram_controller_sim.vvp
    
    if ($LASTEXITCODE -ne 0) {
        throw "Simulation failed with exit code $LASTEXITCODE"
    }
    
} catch {
    Write-Host ""
    Write-Host "[ERROR] Simulation failed: $_" -ForegroundColor Red
    exit 1
}

Write-Host "----------------------------------------" -ForegroundColor Gray
Write-Host ""

# Check if VCD file was generated
if (Test-Path "dram_controller.vcd") {
    Write-Host "[SUCCESS] VCD waveform file generated: dram_controller.vcd" -ForegroundColor Green
    Write-Host ""
    
    # Offer to open GTKWave if available
    if (Test-Path $GtkwavePath) {
        Write-Host "Open waveforms in GTKWave? (Y/N): " -ForegroundColor Cyan -NoNewline
        $Response = Read-Host
        if ($Response -eq 'Y' -or $Response -eq 'y') {
            Write-Host "[INFO] Launching GTKWave..." -ForegroundColor Yellow
            Start-Process $GtkwavePath -ArgumentList "dram_controller.vcd"
        }
    } else {
        Write-Host "To view waveforms, run:" -ForegroundColor Cyan
        Write-Host "  $GtkwavePath dram_controller.vcd" -ForegroundColor White
    }
} else {
    Write-Host "[WARNING] VCD file not generated" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Simulation Complete" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Return to project root
Set-Location $ProjectRoot
