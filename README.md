# RISC-V RV32I Processor in Verilog

A 32-bit RISC-V processor implementing the **RV32I base integer instruction set**, designed from scratch in Verilog. The project includes a **single-cycle core** and a **5-stage pipelined core** with data forwarding and hazard handling, both verified with self-checking testbenches and real assembly programs.

---

## Table of Contents

1. [About the Project](#about-the-project)
2. [Key Features](#key-features)
3. [What is RISC-V?](#what-is-risc-v)
4. [Architecture Overview](#architecture-overview)
5. [Single-Cycle Core](#single-cycle-core)
6. [Pipelined Core](#pipelined-core)
7. [Supported Instructions](#supported-instructions)
8. [Repository Structure](#repository-structure)
9. [Getting Started](#getting-started)
10. [Running Programs](#running-programs)
11. [Verification](#verification)
12. [Results](#results)
13. [FPGA Implementation](#fpga-implementation)
14. [Challenges and Learnings](#challenges-and-learnings)
15. [Future Work](#future-work)
16. [References](#references)

---

## About the Project

This project is a complete hardware implementation of a RISC-V CPU, built to understand how a processor works from the ground up: instruction decoding, datapath design, control logic, pipelining, and hazard resolution.

The design is built in two stages:

| Stage | Design | Description |
|---|---|---|
| 1 | Single-cycle CPU | Every instruction completes in one clock cycle. A simple, easy-to-verify baseline. |
| 2 | 5-stage pipelined CPU | Overlaps instruction execution for higher throughput. Adds forwarding, stalling and flushing. |

Both cores run the same test programs, so their behaviour can be compared directly.

---

## Key Features

- Full **RV32I** base integer ISA (excluding `FENCE`, `ECALL`, `EBREAK`)
- **Single-cycle** implementation (CPI = 1)
- **5-stage pipeline** (IF, ID, EX, MEM, WB)
- **Forwarding unit** (EX-to-EX and MEM-to-EX) to resolve data hazards
- **Hazard detection unit** that stalls on load-use hazards
- **Control hazard handling** by flushing on taken branches and jumps
- Byte, halfword and word memory access (`lb`, `lh`, `lw`, `sb`, `sh`, `sw`)
- **Self-checking testbenches** for every module and for the full CPU
- Test programs written in RISC-V assembly and assembled with RARS
- [Optional] Synthesized and tested on an FPGA board

---

## What is RISC-V?

RISC-V is an open, royalty-free instruction set architecture (ISA) originally developed at UC Berkeley. Unlike proprietary ISAs, anyone can implement it without licensing fees. The base RV32I ISA has just 37 instructions, which makes it ideal for learning processor design while remaining a real, industry-relevant architecture.

---

## Architecture Overview

```
                    +------------------------------------------+
                    |               RISC-V CPU                 |
                    |                                          |
 Instruction  <---> |  Fetch -> Decode -> Execute -> Memory -> WB  | <---> Data
   Memory           |                                          |       Memory
                    |   PC   RegFile   ALU    Control   ImmGen |
                    +------------------------------------------+
```

| Parameter | Value |
|---|---|
| ISA | RV32I |
| Data width | 32-bit |
| Registers | 32 (x0 hardwired to 0) |
| Memory model | Harvard (separate instruction and data memory) |
| Endianness | Little-endian |
| Address space | [e.g. 4 KB instruction, 4 KB data] |

> Datapath diagrams: [`docs/single_cycle_datapath.png`](docs/single_cycle_datapath.png), [`docs/pipeline_datapath.png`](docs/pipeline_datapath.png)

---

## Single-Cycle Core

All stages happen within one clock period:

1. **Fetch**: read the instruction at `PC` from instruction memory
2. **Decode**: control unit generates signals; register file reads `rs1`, `rs2`; immediate generator extracts the immediate
3. **Execute**: ALU computes the result, address or branch comparison
4. **Memory**: load or store accesses data memory
5. **Write-back**: result is written to `rd`; PC updates

### Modules

| Module | Function |
|---|---|
| `pc.v` | Program counter register |
| `instr_mem.v` | Instruction ROM, loaded from a `.hex` file |
| `regfile.v` | 32x32 register file, 2 read ports, 1 write port |
| `imm_gen.v` | Immediate extraction and sign extension for all formats |
| `control.v` | Main decoder: opcode to control signals |
| `alu_control.v` | Generates the ALU operation from `ALUOp`, `funct3`, `funct7` |
| `alu.v` | Arithmetic, logic, shift and comparison unit |
| `data_mem.v` | Data RAM with byte/halfword/word access |
| `top.v` | Top-level single-cycle CPU |

---

## Pipelined Core

The pipelined core splits the datapath into five stages separated by pipeline registers (`IF/ID`, `ID/EX`, `EX/MEM`, `MEM/WB`), allowing up to five instructions to be in flight at once.

### Hazard Handling

| Hazard | Cause | Solution |
|---|---|---|
| Data (RAW) | An instruction needs a result that is not yet written back | **Forwarding unit** routes results from EX/MEM and MEM/WB back to the ALU inputs |
| Load-use | An instruction uses a loaded value in the very next cycle | **Hazard detection unit** inserts a one-cycle stall (bubble), then forwards |
| Control | Branch/jump changes the PC after later instructions are fetched | **Flush** the IF/ID and ID/EX registers when a branch is taken |

### Additional Pipeline Modules

| Module | Function |
|---|---|
| `if_id_reg.v`, `id_ex_reg.v`, `ex_mem_reg.v`, `mem_wb_reg.v` | Pipeline registers |
| `forwarding_unit.v` | Selects ALU operand sources to resolve RAW hazards |
| `hazard_unit.v` | Detects load-use hazards; controls stall and flush |
| `top_pipelined.v` | Top-level pipelined CPU |

---

## Supported Instructions

| Type | Instructions |
|---|---|
| **R-type** | `add` `sub` `sll` `slt` `sltu` `xor` `srl` `sra` `or` `and` |
| **I-type (ALU)** | `addi` `slti` `sltiu` `xori` `ori` `andi` `slli` `srli` `srai` |
| **I-type (load)** | `lb` `lh` `lw` `lbu` `lhu` |
| **S-type** | `sb` `sh` `sw` |
| **B-type** | `beq` `bne` `blt` `bge` `bltu` `bgeu` |
| **U-type** | `lui` `auipc` |
| **J-type** | `jal` `jalr` |

Not implemented: `FENCE`, `ECALL`, `EBREAK`, CSR instructions, and any ISA extensions (M, A, F, D, C).

---

## Repository Structure

```
riscv-cpu/
├── README.md
├── src/
│   ├── single_cycle/        # Single-cycle core
│   │   ├── alu.v
│   │   ├── alu_control.v
│   │   ├── control.v
│   │   ├── data_mem.v
│   │   ├── imm_gen.v
│   │   ├── instr_mem.v
│   │   ├── pc.v
│   │   ├── regfile.v
│   │   └── top.v
│   └── pipelined/           # Pipelined core
│       ├── forwarding_unit.v
│       ├── hazard_unit.v
│       ├── if_id_reg.v
│       ├── id_ex_reg.v
│       ├── ex_mem_reg.v
│       ├── mem_wb_reg.v
│       └── top_pipelined.v
├── tb/                      # Testbenches
│   ├── alu_tb.v
│   ├── regfile_tb.v
│   ├── imm_gen_tb.v
│   ├── control_tb.v
│   ├── top_tb.v
│   └── top_pipelined_tb.v
├── programs/                # Test programs (.asm and .hex)
├── docs/                    # Diagrams and notes
└── fpga/                    # Constraints and board files (optional)
```

---

## Getting Started

### Prerequisites

- [Icarus Verilog](https://bleyer.org/icarus/) (simulator)
- [GTKWave](https://gtkwave.sourceforge.net/) (waveform viewer)
- [RARS](https://github.com/TheThirdOne/rars) (RISC-V assembler and simulator)
- Git
- [Optional] Vivado / Gowin EDA for FPGA synthesis

### Clone

```bash
git clone https://github.com/<your-username>/riscv-cpu.git
cd riscv-cpu
```

---

## Running Programs

### Simulate the single-cycle CPU

```bash
iverilog -o single_sim tb/top_tb.v src/single_cycle/*.v
vvp single_sim
gtkwave cpu.vcd
```

### Simulate the pipelined CPU

```bash
iverilog -o pipe_sim tb/top_pipelined_tb.v src/pipelined/*.v src/single_cycle/alu.v src/single_cycle/regfile.v src/single_cycle/imm_gen.v src/single_cycle/control.v src/single_cycle/alu_control.v src/single_cycle/data_mem.v src/single_cycle/instr_mem.v
vvp pipe_sim
gtkwave pipeline.vcd
```

### Run your own program

1. Write RISC-V assembly in RARS and save it to `programs/`.
2. Assemble, then **File > Dump Memory** (text segment, *Hexadecimal Text*) to `programs/<name>.hex`.
3. Point `instr_mem.v` at the new file: `$readmemh("programs/<name>.hex", mem);`
4. Re-run the simulation.

---

## Verification

Verification is done at three levels.

**1. Unit testing.** Each module (ALU, register file, immediate generator, control unit, and so on) has a self-checking testbench that reports `PASS`/`FAIL` for every case.

**2. Program-level testing.** Assembly programs exercising each instruction class run on the full CPU, and final register and memory contents are checked against expected values.

| Test program | What it checks |
|---|---|
| `test_alu.asm` | All R-type and I-type arithmetic, logic and shifts |
| `test_mem.asm` | Loads and stores of byte, halfword and word, signed and unsigned |
| `test_branch.asm` | All six branch types, taken and not taken |
| `test_jump.asm` | `jal`, `jalr`, return addresses |
| `test_hazards.asm` | RAW hazards, load-use stalls, branch flushes (pipelined core) |
| `test_fib.asm` | Fibonacci sequence, a real multi-instruction program |

**3. Cross-checking.** Results are compared against RARS (and optionally the Spike reference simulator) for the same programs.

Both cores produce identical architectural results on all test programs.

---

## Results

> Replace the values below with your actual measured results.

| Metric | Single-Cycle | Pipelined |
|---|---|---|
| Tests passed | [X / X] | [X / X] |
| CPI (Fibonacci test) | 1.00 | [e.g. 1.2] |
| Cycles for [benchmark] | [N] | [N] |
| Max clock frequency (FPGA) | [X MHz] | [X MHz] |
| LUTs / registers used | [X / X] | [X / X] |

**Example waveform:** `docs/waveform_pipeline.png`

---

## Challenges and Learnings


## Future Work

- M-extension (hardware multiply/divide)
- Branch prediction (static, then dynamic)
- Instruction and data caches
- CSR support and basic privileged mode (machine mode)
- Running a C program compiled with the RISC-V GCC toolchain
- Formal verification with riscv-formal

---

## References

- Patterson and Hennessy, *Computer Organization and Design: RISC-V Edition*
- [RISC-V Unprivileged ISA Specification](https://docs.riscv.org/reference/isa/_attachments/riscv-unprivileged.pdf)
- [UC Berkeley CS61C](https://cs61c.org)
- Samir Palnitkar, *Verilog HDL: A Guide to Digital Design and Synthesis*

---

## Author

**Astha Singh**, ECE undergraduate, IGDTUW


## License

MIT License. See `LICENSE` for details.
