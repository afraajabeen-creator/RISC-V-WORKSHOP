# Module 2: Introduction to ABI and Basic Verification Flow

## Introduction

This module covers Day 2 of the RISC-V workshop. Module 1 showed how a C program becomes RISC-V instructions. This module looks at how functions share data through registers, and how a program runs on a real CPU design.

In the labs, I called an assembly function from a C program, ran it on Spike, and then ran the program on the PicoRV32 CPU using a Verilog simulation.

**Tools used**

| Tool | Purpose |
|---|---|
| Ubuntu 18.04 on VirtualBox | Lab environment |
| `riscv64-unknown-elf-gcc` 8.3.0 | Compiles C and assembly programs for RISC-V |
| `riscv64-unknown-elf-objdump` | Shows the assembly code of a compiled program |
| `spike` with `pk` | Runs RISC-V programs |
| `iverilog` and `vvp` | Compile and run Verilog simulations |
| PicoRV32 | 32-bit RISC-V CPU core written in Verilog |

## Contents

1. [RV-D2SK1 - Application Binary Interface (ABI)](#rv-d2sk1---application-binary-interface-abi)
2. [RV-D2SK2 - Lab work using ABI function calls](#rv-d2sk2---lab-work-using-abi-function-calls)
3. [RV-D2SK3 - Basic verification flow using iverilog](#rv-d2sk3---basic-verification-flow-using-iverilog)
4. [Conclusion](#conclusion)

---

## RV-D2SK1 - Application Binary Interface (ABI)

### L1 - Introduction To Application Binary Interface

A computer system is built in layers, and each layer talks to the next one through an interface.

| Interface | Connects | Example |
|---|---|---|
| API (Application Programming Interface) | Application program and standard libraries | Calling `printf` from `stdio.h` |
| ABI (Application Binary Interface) | Compiled program and the operating system or other compiled code | Passing a function argument in register `a0` |
| ISA (Instruction Set Architecture) | Software and hardware | RISC-V, ARM, x86 |
| RTL (Register Transfer Level) | ISA and the physical hardware | Verilog code of a CPU |

The API works at the source code level, while the ABI works at the binary level. The ABI is also called the **system call interface**, because a program uses it to request services from the operating system. These requests are made through registers, so the ABI defines what each register is used for.

![Introduction to the Application Binary Interface](images/abi_introduction.png)

### L2 - Memory Allocation For Double Words

**XLEN** is the width of a register. It is 64 bits for RV64 and 32 bits for RV32. RISC-V has 32 integer registers, `x0` to `x31`.

Data can be placed in a 64-bit register in two ways:

1. Load it directly into the register.
2. Store it in memory first, then load it into the register.

As there are only 32 registers, larger amounts of data are kept in memory and loaded when needed.

Memory is **byte-addressable**, which means every address holds 8 bits. A doubleword is 64 bits, so it takes up 8 addresses. For an array `M` of three doublewords starting at address 0:

| Element | Addresses used |
|---|---|
| `M[0]` | 0 to 7 |
| `M[1]` | 8 to 15 |
| `M[2]` | 16 to 23 |

RISC-V normally uses the **little-endian** system, where the least significant byte is stored at the lowest address. In this example, the lowest byte `10111111` is at address 16 and the highest byte `01110010` is at address 23.

![Memory allocation for doublewords](images/memory_allocation_doubleword.png)

### L3 - Load, Add And Store Instructions With Example

This example reads `M[2]` from memory, adds a value to it, and stores the result in `M[1]`. Register `x23` holds the starting address of the array, which is 0 here.

```asm
ld   x8, 16(x23)     # x8 = M[2], read from address x23 + 16
add  x8, x24, x8     # x8 = x24 + x8
sd   x8, 8(x23)      # M[1] = x8, written to address x23 + 8
```

| Instruction | Full name | Type | What it works on |
|---|---|---|---|
| `ld` | Load doubleword | I-type | A register and an immediate value |
| `add` | Add | R-type | Registers only |
| `sd` | Store doubleword | S-type | Two source registers and an immediate value |

Every instruction here is 32 bits long and is divided into fields:

| Type | Bits 31-25 | Bits 24-20 | Bits 19-15 | Bits 14-12 | Bits 11-7 | Bits 6-0 |
|---|---|---|---|---|---|---|
| I-type | immediate[11:5] | immediate[4:0] | rs1 | funct3 | rd | opcode |
| R-type | funct7 | rs2 | rs1 | funct3 | rd | opcode |
| S-type | immediate[11:5] | rs2 | rs1 | funct3 | immediate[4:0] | opcode |

- **rd** is the destination register.
- **rs1** and **rs2** are the source registers.
- **immediate** is a constant, used here as the address offset.
- **opcode**, **funct3** and **funct7** tell the CPU which operation to perform.

![Load, add and store instructions](images/load_add_store_instructions.png)

### L4 - Concluding 32-registers And Their Respective ABI Names

Each register field (`rd`, `rs1`, `rs2`) is 5 bits wide. Five bits can represent 2<sup>5</sup> = 32 values, which is why there are **32 registers**.

The ABI gives each register a name based on its use:

| Register | ABI name | Usage | Saved by |
|---|---|---|---|
| `x0` | `zero` | Always 0 | - |
| `x1` | `ra` | Return address | Caller |
| `x2` | `sp` | Stack pointer | Callee |
| `x3` | `gp` | Global pointer | - |
| `x4` | `tp` | Thread pointer | - |
| `x5`-`x7` | `t0`-`t2` | Temporaries | Caller |
| `x8` | `s0` / `fp` | Saved register or frame pointer | Callee |
| `x9` | `s1` | Saved register | Callee |
| `x10`-`x11` | `a0`-`a1` | Function arguments and return values | Caller |
| `x12`-`x17` | `a2`-`a7` | Function arguments | Caller |
| `x18`-`x27` | `s2`-`s11` | Saved registers | Callee |
| `x28`-`x31` | `t3`-`t6` | Temporaries | Caller |

- **Caller-saved:** the called function may change these registers, so the calling function must save any values it still needs.
- **Callee-saved:** the called function must restore these registers to their original values before it returns.

![Registers and their ABI names](images/registers_abi_names.png)

> **Note:** The slide lists `t3`-`t6` as callee-saved. In the standard RISC-V calling convention, all temporary registers are caller-saved, as shown in the table above.

---

## RV-D2SK2 - Lab work using ABI function calls

### L1 - Study New Algorithm For Sum 1 to N Using ASM

In this lab, the sum from 1 to N is calculated by an assembly function instead of C. The main C program calls the function and passes values to it using the ABI registers.

| Register | Use in this program |
|---|---|
| `a0` | Input: starting value 0. Output: final sum |
| `a1` | Input: `count + 1`, which is 10 |
| `a2` | Loop limit, 10 |
| `a3` | Number being added, which increases by 1 each time |
| `a4` | Running sum |

**Algorithm:**

1. The C program calls the function with `a0 = 0` and `a1 = 10`.
2. Set `a4` and `a3` to 0, and store 10 in `a2`.
3. Add `a3` to `a4`.
4. Increase `a3` by 1.
5. If `a3` is less than `a2`, go back to step 3.
6. Copy the sum from `a4` to `a0` and return to the C program.

![Flowchart of the algorithm](images/sum_algorithm_flowchart.png)

### L2 - Review ASM Function Call

**C program: `1to9_custom.c`**

```c
#include <stdio.h>

extern int load(int x, int y);

int main() {
        int result = 0;
        int count = 9;
        result = load(0x0, count+1);
        printf("Sum of number from 1 to %d is %d\n", count, result);
}
```

The `extern` keyword tells the compiler that the `load` function is defined in another file.

**Assembly function: `load.S`**

```asm
.section .text
.global load
.type load, @function

load:
        add     a4, a0, zero // Initialize sum register a4 with 0x0
        add     a2, a0, a1   // store count of 10 in register a2. Register a1 is loaded with 0xa (decimal 10) from main program
        add     a3, a0, zero // initialize intermediate sum register a3 by 0
loop:   add     a4, a3, a4   // Incremental addition
        addi    a3, a3, 1    // Increment intermediate register by 1
        blt     a3, a2, loop // If a3 is less than a2, branch to label named <loop>
        add     a0, a4, zero // Store final result to register a0 so that it can be read by main program
        ret
```

| Line | Purpose |
|---|---|
| `.section .text` | Places the code in the program's instruction section |
| `.global load` | Makes `load` visible to other files, so the C program can call it |
| `.type load, @function` | Marks `load` as a function |
| `ret` | Returns to the address stored in `ra` |

![C program and assembly function](images/1to9_custom_c_and_load_asm.png)

### L3 - Simulate New C Program With Function Call

Both files are compiled together and run on Spike:

```bash
riscv64-unknown-elf-gcc -Ofast -mabi=lp64 -march=rv64i -o 1to9_custom.o 1to9_custom.c load.S
spike pk 1to9_custom.o
```

Output:

```text
bbl loader
Sum of number from 1 to 9 is 45
```

The result is correct: 1 + 2 + 3 + 4 + 5 + 6 + 7 + 8 + 9 = 45.

![Compiling and running on Spike](images/1to9_custom_code_output.png)

Next, I looked at the assembly code:

```bash
riscv64-unknown-elf-objdump -d 1to9_custom.o | less
```

The `main` function shows the ABI in action:

| Address | Instruction | What it does |
|---|---|---|
| `100b4` | `li a1,10` | Puts the second argument, `count + 1`, in `a1` |
| `100b8` | `li a0,0` | Puts the first argument, 0, in `a0` |
| `100bc` | `sd ra,8(sp)` | Saves the return address on the stack |
| `100c0` | `jal ra,101bc <load>` | Calls the `load` function |
| `100c4` | `mv a2,a0` | Takes the result from `a0` and passes it to `printf` |
| `100d4` | `jal ra,10434 <printf>` | Prints the result |

![Assembly code of main](images/1to9_custom_objdump_main.png)

---

## RV-D2SK3 - Basic verification flow using iverilog

### L1 - Lab To Run C-Program On RISC-V CPU

Spike is a software model of RISC-V. In this lab, the program runs on an actual CPU design instead: **PicoRV32**, a 32-bit RISC-V core written in Verilog. The design is simulated using Icarus Verilog (`iverilog`).

**Verification flow:**

```text
C program + assembly function
            |
            v
     RISC-V compiler
            |
            v
   Hex file (firmware)
            |
            v
 Testbench loads it into memory
            |
            v
   PicoRV32 CPU executes it
            |
            v
   Output shown on the terminal
```

#### Getting the lab files

```bash
git clone https://github.com/kunalg123/riscv_workshop_collaterals.git
cd riscv_workshop_collaterals/labs
ls -ltr
```

| File | Purpose |
|---|---|
| `picorv32.v` | Verilog code of the PicoRV32 CPU |
| `testbench.v` | Provides the clock, reset and memory, and connects them to the CPU |
| `1to9_custom.c` and `load.S` | The C program and assembly function |
| `start.S` | Sets the registers to 0 and sets up the stack pointer |
| `syscalls.c` | Lets functions such as `printf` work without an operating system |
| `riscv.ld` and `start.ld` | Linker scripts that decide where the code is placed in memory |
| `hex8tohex32.py` | Converts the 8-bit hex file into a 32-bit hex file |
| `rv32im.sh` | Script that runs all the steps |

#### What the script does

The main commands in `rv32im.sh` are:

| Step | Command used | Result |
|---|---|---|
| 1. Compile | `riscv64-unknown-elf-gcc -c -mabi=ilp32 -march=rv32im` | Object files (`.o`) |
| 2. Link | `riscv64-unknown-elf-gcc` with `riscv.ld` and `start.ld` | `firmware.elf` and `start.elf` |
| 3. Convert to hex | `riscv64-unknown-elf-objcopy -O verilog` | `firmware.hex` |
| 4. Convert to 32-bit words | `python3 hex8tohex32.py firmware.hex > firmware32.hex` | `firmware32.hex` |
| 5. Compile the Verilog | `iverilog -o testbench.vvp testbench.v picorv32.v` | `testbench.vvp` |
| 6. Run the simulation | `vvp -N testbench.vvp` | Output on the terminal |

This lab uses `-march=rv32im` and `-mabi=ilp32` because PicoRV32 is a 32-bit CPU. The earlier labs used `rv64i` and `lp64` for 64-bit programs.

#### Running the simulation

```bash
chmod 777 rv32im.sh
./rv32im.sh
```

The program in this folder starts with `count = 2`. I then changed it to 3 using `vim 1to9_custom.c` and ran the script again.

| count | Output |
|---|---|
| 2 | `Sum of number from 1 to 2 is 3` |
| 3 | `Sum of number from 1 to 3 is 6` |

![Output of the PicoRV32 simulation](images/picorv32_simulation_output.png)

`TRAP` is not an error here. When the program finishes, it executes an `ebreak` instruction, which stops the CPU. The testbench then prints `TRAP` and ends the simulation.

#### Looking at the hex files

```bash
vim firmware.hex
vim firmware32.hex
```

`firmware.hex` stores the program one byte at a time, with the lowest byte first:

![8-bit hex file](images/firmware_hex_8bit.png)

`firmware32.hex` stores the same program as 32-bit words. The testbench loads this file into the CPU's memory using `$readmemh`:

![32-bit hex file](images/firmware32_hex_32bit.png)

| File | First instruction |
|---|---|
| `firmware.hex` | `93 00 00 00` |
| `firmware32.hex` | `00000093` |

Reversing the four bytes gives `00000093`, which is the instruction `addi x1, x0, 0`. This sets register `x1` to 0 and is the first instruction in `start.S`.

---

## Conclusion

- The ABI defines how functions use registers, so code written in C and assembly can work together.
- Arguments are passed to a function in registers `a0` to `a7`, and the result is returned in `a0`.
- RISC-V has 32 integer registers because each register field in an instruction is 5 bits wide.
- The C program and assembly function gave the correct sum of 45 on Spike.
- The same approach worked on the PicoRV32 CPU design, which shows how a C program can be used to verify a processor.

## Credits

The lecture slides and lab files are from the VSD RISC-V workshop. The lab screenshots are from my own work.
