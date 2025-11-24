# DRAM Controller

| | |
|-|-|
|[![FreePalestine.Dev](https://freepalestine.dev/badge?t=d&u=0&r=1)](https://freepalestine.dev)|[![FreePalestine.Dev](https://freepalestine.dev/header/1)](https://freepalestine.dev)|
A modular Verilog SDRAM controller (v2.0.0) implementing read/write/refresh with configurable timing and clean architecture. Designed for testability, maintainability, and production use.

Key features
- Modular design: 6 focused RTL modules + utils and testbench
- Full SDRAM support: activate/read/write/precharge/auto-refresh
- Configurable timing: tRCD, tRP, tCAS, tRAS, tRC, tREF
- Comprehensive testbench and documentation
- Parameterizable for different DRAM sizes and bus widths

Project layout (high-level)
- rtl/: top-level, core (fsm, command generator, refresh), utils (timing, address decoding)
- tb/: testbench and behavioral DRAM model
- docs/, scripts/, README.md, CHANGELOG.md, LICENSE

Core modules
- dram_controller_top: integration and CPU interface
- address_decoder: linear → row/column
- refresh_controller: periodic refresh scheduling
- timing_generator: timing/countdown support
- dram_fsm: main state machine (IDLE → ACTIVATE → READ/WRITE → PRECHARGE/REFRESH)
- dram_command_generator: DRAM control signal encoding and bus control
- dram_pkg.vh: shared parameters and encodings

Quick start
- Use Icarus Verilog; simulate via provided scripts (simulate.bat / simulate.ps1 / simulate.sh)
- Manual compile example:
  iverilog -g2012 -o dram_controller_sim <rtl and tb files> && vvp dram_controller_sim && gtkwave dram_controller.vcd

Testing
- Testbench covers reset, single/sequential read-writes, refresh behavior, and pass/fail reporting.

License
- MIT (see LICENSE)

Version: 2.0.0 — Last updated November 2025
