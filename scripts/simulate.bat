@echo off
REM ============================================================================
REM DRAM Controller Simulation Batch Script
REM ============================================================================
REM This batch file runs the PowerShell simulation script with bypass policy
REM Usage: simulate.bat
REM ============================================================================

powershell.exe -ExecutionPolicy Bypass -File "%~dp0simulate.ps1"
pause
