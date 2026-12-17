# RISC-V Workshop

This repository contains my notes, lab work and results from the VSD RISC-V workshop. It starts with the basics of the RISC-V instruction set and goes up to running a C program on a RISC-V CPU design.

## Modules

| Module | Topic | What it covers |
|---|---|---|
| [Module 1](MODULE_1/README.md) | Introduction to RISC-V ISA and GNU compiler toolchain | RISC-V basics, compiling and disassembling C programs, Spike simulation and debugging, signed and unsigned numbers |
| [Module 2](MODULE_2/README.md) | Introduction to ABI and basic verification flow | Registers and ABI names, memory and load/store instructions, calling assembly from C, running a program on the PicoRV32 CPU |

## Lab Highlights

| Lab | Result |
|---|---|
| Sum from 1 to 100 in C | 5050 on both the VM and Spike |
| `-O1` compared with `-Ofast` | `main` reduced from 15 instructions to 12 |
| 64-bit number range | Highest unsigned value: 18446744073709551615 |
| Sum from 1 to 9 using an assembly function | 45 on Spike |
| C program on the PicoRV32 CPU | Sum from 1 to 3 is 6 |

## Tools Used

- **Ubuntu 18.04 on VirtualBox:** lab environment
- **RISC-V GNU toolchain (GCC 8.3.0):** compiling and disassembling programs
- **Spike and pk:** running and debugging RISC-V programs
- **Icarus Verilog:** simulating the CPU design
- **PicoRV32:** RISC-V CPU core used in Module 2

## Repository Structure

```text
RISC-V-WORKSHOP/
├── MODULE_1/
│   ├── images/
│   └── README.md
├── MODULE_2/
│   ├── images/
│   └── README.md
└── README.md
```

## What I Learned

- How a C program is converted into RISC-V instructions and then into binary
- How compiler optimization changes the assembly code
- How to run and debug a RISC-V program one instruction at a time
- How signed and unsigned numbers are stored in 64 bits
- How C and assembly functions share data using ABI registers
- How a CPU design is tested by running a program on it

## Credits

This work is based on the RISC-V workshop by VLSI System Design (VSD). The lecture slides and lab files belong to them, and the lab screenshots are from my own work.
