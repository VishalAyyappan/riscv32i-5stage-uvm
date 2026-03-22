# RISC-V RV32I Processor — SystemVerilog & UVM Verification

A fully synthesizable **5-stage pipelined RISC-V RV32I processor** with a complete **UVM (Universal Verification Methodology) testbench**, simulated using **Cadence Xcelium**.

---

## Features

### RTL Design
- Full **RV32I** instruction set: R, I, S, B, U, J types
- Classic **5-stage pipeline**: Fetch → Decode → Execute → Memory → Writeback
- **Data forwarding unit** — resolves EX/MEM and MEM/WB hazards without stalls
- **Hazard detection unit** — stalls on load-use hazards; flushes on branches/jumps
- **Branch resolution in EX stage** — BEQ, BNE, BLT, BGE, BLTU, BGEU
- **Jump support** — JAL and JALR with correct link register write-back

### UVM Testbench
- Constrained-random instruction generation covering all RV32I opcode classes
- **UVM Sequence Item** with constraints ensuring legal, in-range control flow
- **UVM Agent** (Driver + Sequencer + Monitor)
- **Scoreboard** with per-opcode instruction counts and progress logging
- **Functional Coverage** — covergroups for opcodes, rs1, rs2, rd registers and cross coverage
- **100% functional coverage** of all instruction opcode bins
- Pre-loading instruction memory while reset is held → guaranteed race-free execution

---

## Project Structure

```
RISC_V/
├── rtl/
│   ├── riscv_pkg.sv          # Opcodes, ALU ops, control signal structs
│   ├── riscv_fetch.sv        # IF stage: PC logic, instruction memory interface
│   ├── riscv_decode.sv       # ID stage: register file, control unit, immediate gen
│   ├── riscv_execute.sv      # EX stage: ALU, branch comparator, forwarding muxes
│   ├── riscv_memory.sv       # MEM stage: data memory interface, byte/halfword ext
│   ├── riscv_writeback.sv    # WB stage: result mux, register file write-back
│   ├── riscv_forwarding_unit.sv # Data forwarding (EX/MEM → EX, MEM/WB → EX)
│   ├── riscv_hazard_unit.sv  # Stall (load-use) and flush (branch/jump) control
│   └── riscv_core.sv         # Top-level: wires all pipeline stages together
│
├── uvm/
│   ├── riscv_if.sv           # SystemVerilog interface (includes async IMEM ROM)
│   ├── riscv_instr_item.sv   # UVM sequence item with RV32I constraints
│   ├── riscv_sequences.sv    # UVM sequence driving 1000 random instructions
│   ├── riscv_sequencer.sv    # Standard UVM sequencer
│   ├── riscv_driver.sv       # Pre-loads IMEM before CPU starts
│   ├── riscv_monitor.sv      # Observes instruction fetch, reports to scoreboard
│   ├── riscv_agent.sv        # UVM agent (driver + sequencer + monitor)
│   ├── riscv_scoreboard.sv   # Checks execution, reports per-opcode counts
│   ├── riscv_coverage.sv     # Covergroups: opcode, register, cross coverage
│   ├── riscv_env.sv          # UVM environment
│   ├── riscv_base_test.sv    # UVM test: load IMEM → deassert reset → drain
│   ├── riscv_uvm_pkg.sv      # Package bundling all UVM classes
│   └── tb_top.sv             # Top-level testbench module
│
└── sim/
    └── Makefile              # Cadence Xcelium build/run targets
```

---

## Pipeline Architecture

```
         ┌────────┐   ┌────────┐   ┌─────────┐   ┌────────┐   ┌──────────┐
IMEM ───►│  IF    │──►│  ID    │──►│   EX    │──►│  MEM   │──►│   WB     │
         │ Fetch  │   │ Decode │   │  ALU    │   │D-Cache │   │ Reg File │
         │  PC    │   │ Reg Rd │   │ Branch  │   │        │   │  Write   │
         └────────┘   └────────┘   └─────────┘   └────────┘   └──────────┘
                │          ▲            │  │                         │
                │   Hazard │  flush_d   │  │ forward_a/b             │ result_w
                └──────────┤  flush_e  ─┘  └─────────────────────────┘
                    Unit   │  stall_f/d       Forwarding Unit
```

---

## How to Run (Cadence Xcelium on Linux)

```bash
cd sim/
make run_batch    # Batch simulation (terminal output)
make run_gui      # Open SimVision GUI for waveform debugging
make cm_view      # Open Incisive Metrics Center for coverage viewing
make clean        # Remove all generated simulation files
```

### Requirements
- Cadence Xcelium (tested on **23.09-s003**)
- Linux OS (CentOS / RHEL / Ubuntu)
- Xcelium UVM library (included with Xcelium at `CDNS-1.1d`)

---

## Simulation Results

```
UVM_INFO [TEST] Loading 1000 instructions into IMEM (reset asserted)...
UVM_INFO [TEST] IMEM loaded - signalling reset deassert
UVM_INFO [TEST] Reset deasserted - CPU is now executing
UVM_INFO [SCB]  Progress: 100 instructions executed
UVM_INFO [SCB]  Progress: 200 instructions executed
...
UVM_INFO [SCB]  ====== SCOREBOARD FINAL REPORT ======
UVM_INFO [SCB]    R-type  (ALU reg-reg) : 217
UVM_INFO [SCB]    I-type  (ALU imm    ) : 242
UVM_INFO [SCB]    LOAD                  :  71
UVM_INFO [SCB]    STORE                 :  67
UVM_INFO [SCB]    BRANCH                :  36
UVM_INFO [SCB]    U-type (LUI/AUIPC)    :  21
UVM_INFO [SCB]    JAL                   :   9
UVM_INFO [SCB]    TOTAL instructions    : 663
UVM_INFO [TEST] *** TEST PASSED - 0 Errors, 0 Fatals ***

UVM_ERROR  : 0
UVM_FATAL  : 0
```

> **Note:** 663 committed instructions out of 1000 loaded — the difference accounts for instructions skipped by taken branches and JAL jumps, which is expected and correct pipeline behavior.

---

## Key Design Decisions

| Feature | Implementation |
|---|---|
| Branch resolution | EX stage (1 flush cycle for taken branches) |
| Forwarding | EX/MEM → EX and MEM/WB → EX forwarding paths |
| Load-use hazard | 1-cycle stall + bubble insertion |
| IMEM model | Async ROM inside SV interface (`assign imem_rdata = imem[addr>>2]`) |
| Reset strategy | Held low until UVM driver pre-loads all instructions (race-free) |
| Coverage | Opcode bins, rs1/rs2/rd register usage, opcode×register cross coverage |

---

## Tools & Technologies

![SystemVerilog](https://img.shields.io/badge/SystemVerilog-IEEE%201800-blue)
![UVM](https://img.shields.io/badge/UVM-1.1d-green)
![Cadence Xcelium](https://img.shields.io/badge/Cadence-Xcelium-red)

- **Language:** SystemVerilog (IEEE 1800-2017)
- **Methodology:** UVM (Universal Verification Methodology)
- **Simulator:** Cadence Xcelium 23.09
- **ISA:** RISC-V RV32I (unprivileged base integer)

---

## Author

**Vishal Ayyappan**  
Electrical & Computer Engineering  
*Resume Project — CPU Pre-Silicon Verification*
