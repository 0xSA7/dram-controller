# DRAM Controller - Modular Architecture

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Verilog](https://img.shields.io/badge/Language-Verilog-blue.svg)](https://en.wikipedia.org/wiki/Verilog)
[![Version](https://img.shields.io/badge/Version-2.0.0-green.svg)](CHANGELOG.md)

A fully modular DRAM (Dynamic Random Access Memory) controller implementation in Verilog, following clean architecture principles and industry best practices. The controller manages read, write, and refresh operations for SDRAM while maintaining strict timing requirements.

## ✨ Features

- 🏗️ **Modular Architecture** - 6 independent, focused modules with clear responsibilities
- ⚡ **Full SDRAM Support** - Read, write, and auto-refresh operations
- ⏱️ **Precise Timing Control** - Configurable timing parameters (tRCD, tRP, tCAS, etc.)
- 🔄 **Automatic Refresh** - Periodic refresh cycle management
- 🧪 **Comprehensive Testing** - Complete testbench with pass/fail reporting
- 📚 **Well Documented** - Extensive inline comments and architecture documentation
- 🔧 **Easily Configurable** - Parameterized design for different DRAM types
- 🎯 **Production Ready** - Clean code following SOLID principles

## Project Structure

```
dram-controller/
├── rtl/                          # RTL source files
│   ├── dram_controller_top.v     # Top-level integration module
│   ├── core/                     # Core controller modules
│   │   ├── dram_fsm.v            # Main finite state machine
│   │   ├── dram_command_generator.v  # DRAM signal generator
│   │   └── refresh_controller.v  # Refresh cycle manager
│   └── utils/                    # Utility modules
│       ├── dram_pkg.vh           # Package with shared definitions
│       ├── address_decoder.v     # Address decomposition logic
│       └── timing_generator.v    # Timing delay generator
├── tb/                           # Testbench files
│   ├── dram_controller_tb.v      # Main testbench
│   └── dram_model_simple.v       # Behavioral DRAM model
├── docs/                         # Documentation
│   └── architecture.md           # Architecture details
├── scripts/                      # Build and simulation scripts
│   ├── simulate.ps1              # PowerShell simulation script
│   └── compile.ps1               # Compilation script
└── README.md                     # This file
```

## Architecture

### Design Principles

1. **Single Responsibility Principle (SRP)**: Each module has one clearly defined purpose
2. **Separation of Concerns**: Logic is divided into independent, cohesive modules
3. **Modularity**: Components can be tested and modified independently
4. **Scalability**: Easy to extend with new features or different DRAM types
5. **Maintainability**: Clear interfaces and comprehensive documentation

### Module Hierarchy

```
dram_controller_top
├── address_decoder          (Address decomposition)
├── refresh_controller       (Periodic refresh management)
├── timing_generator         (Timing delays)
├── dram_fsm                 (Main control state machine)
└── dram_command_generator   (DRAM signal generation)
```

## Module Descriptions

### 1. **dram_controller_top.v** - Top-Level Integration
- **Purpose**: Integrates all submodules and provides clean external interfaces
- **Responsibilities**:
  - Connect CPU interface to internal modules
  - Route signals between submodules
  - Manage bidirectional DRAM data bus
  - Capture read data from DRAM

### 2. **address_decoder.v** - Address Decomposition
- **Purpose**: Convert linear CPU address into row and column addresses
- **Responsibilities**:
  - Split address into row (upper bits) and column (lower bits)
  - Latch addresses for stable DRAM access
  - Provide both combinational and registered outputs

### 3. **refresh_controller.v** - Refresh Management
- **Purpose**: Ensure DRAM data integrity through periodic refresh
- **Responsibilities**:
  - Generate refresh requests at configured intervals
  - Track which row needs refresh next
  - Cycle through all rows sequentially
  - Signal FSM when refresh is needed

### 4. **timing_generator.v** - Timing Control
- **Purpose**: Generate precise timing delays for DRAM operations
- **Responsibilities**:
  - Support multiple timing parameters (tRCD, tRP, tCAS, etc.)
  - Provide configurable countdown timer
  - Signal when timing requirements are met
  - Enable precise DRAM timing compliance

### 5. **dram_fsm.v** - Main Controller FSM
- **Purpose**: Control state machine orchestrating all DRAM operations
- **Responsibilities**:
  - Sequence through operational states
  - Prioritize refresh over CPU requests
  - Generate control signals for other modules
  - Manage read/write operation flow
  - Coordinate timing requirements

**State Machine States**:
- `IDLE`: Ready for new requests
- `ACTIVATE`: Row activation (RAS assertion)
- `RCD_WAIT`: Wait for tRCD timing
- `READ_CAS`: Column access for read
- `READ_WAIT`: CAS latency wait
- `READ_DATA`: Capture read data
- `WRITE_CAS`: Column access for write
- `WRITE_DATA`: Drive write data
- `PRECHARGE`: Row deactivation
- `REFRESH`: Auto-refresh cycle

### 6. **dram_command_generator.v** - Signal Generation
- **Purpose**: Translate FSM commands into DRAM control signals
- **Responsibilities**:
  - Generate RAS, CAS, WE, CS, CKE signals
  - Multiplex row/column addresses
  - Control bidirectional data bus
  - Implement SDRAM command encoding

### 7. **dram_pkg.vh** - Shared Definitions
- **Purpose**: Centralize parameters and constants
- **Responsibilities**:
  - Define timing parameter defaults
  - Provide state machine encodings
  - Standardize DRAM command codes
  - Enable easy configuration changes

## Key Features

### Functional Requirements
1. ✅ Address decomposition (row + column)
2. ✅ Read/write operation control
3. ✅ Precise timing signal generation
4. ✅ Automatic periodic refresh
5. ✅ CPU status signaling (ready, busy, data valid)

### DRAM Timing Support
- **tRCD**: RAS to CAS delay (default: 3 cycles)
- **tRP**: Row precharge time (default: 3 cycles)
- **tRAS**: Row active time (default: 7 cycles)
- **tCAS**: CAS latency (default: 2 cycles)
- **tRC**: Row cycle time (default: 10 cycles)
- **tREF**: Refresh cycle time (default: 8 cycles)

### Configuration Parameters
All timing and size parameters are configurable through module parameters:
- Row address width
- Column address width
- Data bus width
- Refresh interval
- All timing parameters

## Interfaces

### CPU Interface
| Signal | Direction | Description |
|--------|-----------|-------------|
| `cpu_addr` | Input | Linear address (row + column) |
| `cpu_data_in` | Input | Write data |
| `cpu_data_out` | Output | Read data |
| `cpu_read_req` | Input | Read request |
| `cpu_write_req` | Input | Write request |
| `cpu_ready` | Output | Controller ready for operation |
| `cpu_busy` | Output | Controller busy |
| `cpu_data_valid` | Output | Read data valid |
| `cpu_refresh_active` | Output | Refresh in progress |

### DRAM Interface
| Signal | Direction | Description |
|--------|-----------|-------------|
| `dram_addr` | Output | Multiplexed row/column address |
| `dram_dq` | Inout | Bidirectional data bus |
| `dram_ras_n` | Output | Row Address Strobe (active low) |
| `dram_cas_n` | Output | Column Address Strobe (active low) |
| `dram_we_n` | Output | Write Enable (active low) |
| `dram_cs_n` | Output | Chip Select (active low) |
| `dram_cke` | Output | Clock Enable |

## 🚀 Quick Start

**New to the project?** Check out the [Getting Started Guide](docs/GETTING_STARTED.md) for a complete tutorial.

### Prerequisites

- **Icarus Verilog** - For compilation and simulation
  - Download: https://bleyer.org/icarus/
- **GTKWave** - For waveform viewing (included with Icarus Verilog)
- **PowerShell 5.1+** or Batch support (Windows)

### Running Simulation

**Option 1: Windows Batch (Recommended)**
```cmd
cd scripts
simulate.bat
```

**Option 2: PowerShell**
```powershell
cd scripts
.\simulate.ps1
```

**Option 3: Linux/Mac**
```bash
cd scripts
chmod +x simulate.sh
./simulate.sh
```

See the [Getting Started Guide](docs/GETTING_STARTED.md) for detailed instructions and troubleshooting.

### Manual Compilation
```bash
# Compile all files
iverilog -g2012 -o dram_controller_sim \
  rtl/utils/address_decoder.v \
  rtl/utils/timing_generator.v \
  rtl/core/refresh_controller.v \
  rtl/core/dram_fsm.v \
  rtl/core/dram_command_generator.v \
  rtl/dram_controller_top.v \
  tb/dram_model_simple.v \
  tb/dram_controller_tb.v

# Run simulation
vvp dram_controller_sim

# View waveforms
gtkwave dram_controller.vcd
```

## Testing

The testbench (`tb/dram_controller_tb.v`) includes:
- Reset verification
- Single write/read operations
- Sequential write/read operations
- Refresh cycle observation
- Data integrity verification
- Automatic pass/fail reporting

### Test Coverage
- ✅ Address decomposition validation
- ✅ Read operation timing
- ✅ Write operation timing
- ✅ Refresh cycle execution
- ✅ State machine transitions
- ✅ Data integrity

## Design Improvements Over Original

### 1. **Modularity**
- **Before**: Single 535-line monolithic file
- **After**: 8 focused modules with clear responsibilities

### 2. **Maintainability**
- **Before**: All logic intertwined
- **After**: Independent modules, easy to modify

### 3. **Testability**
- **Before**: Difficult to test individual components
- **After**: Each module can be tested independently

### 4. **Readability**
- **Before**: Complex, nested logic
- **After**: Clear module hierarchy with documentation

### 5. **Reusability**
- **Before**: Hard to reuse components
- **After**: Modules can be used in other designs

### 6. **Scalability**
- **Before**: Difficult to add features
- **After**: Easy to extend with new functionality

## Future Enhancements

Possible extensions to this design:
1. Bank interleaving support
2. Burst mode operations
3. DDR (Double Data Rate) support
4. Power-down modes
5. Error detection/correction
6. Performance counters
7. Advanced refresh strategies (partial array refresh)

## 📖 Documentation

- **[Getting Started Guide](docs/GETTING_STARTED.md)** - Complete tutorial for beginners ⭐
- **[Architecture Guide](docs/architecture.md)** - Detailed system architecture and design decisions
- **[Project Structure](PROJECT_TREE.md)** - Complete file organization and module breakdown
- **[Examples](examples/README.md)** - Usage patterns and code examples
- **[Contributing Guide](CONTRIBUTING.md)** - How to contribute to this project
- **[Changelog](CHANGELOG.md)** - Version history and changes

## 🤝 Contributing

Contributions are welcome! Please read our [Contributing Guide](CONTRIBUTING.md) for details on our code of conduct and the process for submitting pull requests.

### Ways to Contribute
- 🐛 Report bugs and issues
- 💡 Suggest new features or improvements
- 📝 Improve documentation
- 🔧 Submit pull requests

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🌟 Acknowledgments

- JEDEC SDRAM Standards
- "Digital Design and Computer Architecture" - Harris & Harris
- Industry DRAM controller reference implementations

## 📞 Contact & Support

- **Issues**: Please use the [GitHub Issues](../../issues) page
- **Discussions**: Start a discussion for questions and ideas

## ⭐ Star History

If you find this project useful, please consider giving it a star! It helps others discover the project.

---

**Version**: 2.0.0  
**Last Updated**: November 2025  
**Maintained**: Yes ✅
