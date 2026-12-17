# Module 1: Introduction to RISC-V ISA and GNU Compiler Toolchain

## Introduction

This module covers Day 1 of the RISC-V workshop. It follows a program from C code to the instructions a processor runs, then looks at how 64-bit numbers are stored.

In the labs, I wrote small C programs, compiled them for RISC-V, read the assembly the compiler produced, and ran and debugged them on the Spike simulator.

**Tools used**

| Tool | Purpose |
|---|---|
| Ubuntu 18.04 on VirtualBox | Lab environment |
| `gcc` | Compiles C programs for the VM itself |
| `riscv64-unknown-elf-gcc` 8.3.0 | Compiles C programs for RISC-V |
| `riscv64-unknown-elf-objdump` | Shows the assembly code of a compiled program |
| `spike` with `pk` | Runs and debugs RISC-V programs |

## Contents

1. [RV-D1SK1 - Introduction to RISC-V basic keywords](#rv-d1sk1---introduction-to-risc-v-basic-keywords)
2. [RV-D1SK2 - Labwork for RISC-V software toolchain](#rv-d1sk2---labwork-for-risc-v-software-toolchain)
3. [RV-D1SK3 - Integer number representation](#rv-d1sk3---integer-number-representation)
4. [Conclusion](#conclusion)

---

## RV-D1SK1 - Introduction to RISC-V basic keywords

### L1 - Introduction

RISC-V is an open Instruction Set Architecture (ISA). An ISA is the list of instructions a processor understands, so it acts as the contract between software and hardware.

There are three stages between a program and a chip:

1. **Architecture:** a C program is compiled into RISC-V instructions.
2. **Implementation:** a CPU core that understands those instructions is written in RTL. The example here is the `picorv32` core.
3. **Layout:** the RTL is converted into a physical chip layout. The example here uses `qflow`.

![RISC-V architecture to implementation to layout](images/introduction_architecture_to_layout.png)

### L2 - From Apps To Hardware

Hardware cannot run an application directly. System software first converts it into a form the hardware understands.

| Part | What it does |
|---|---|
| Operating system | Handles I/O, allocates memory and provides low-level system functions |
| Compiler | Converts code such as C or C++ into instructions for the target ISA |
| Assembler | Converts those instructions into binary |
| Hardware | Executes the binary |

![Flow from application software to hardware](images/apps_to_hardware_flow.png)

**Example: a stopwatch app**

The stopwatch is written as a C function. The compiler turns it into RISC-V assembly, the assembler turns that into binary, and the chip runs it.

![Stopwatch app example](images/stopwatch_app_to_hardware.png)

**Where the HDL fits in**

The hardware must be designed to understand each instruction. For example, `add x6, x10, x6` is assembled into this 32-bit pattern:

```text
00000000011001010000001100110011
```

RTL written in a hardware description language (HDL) decodes this pattern. The RTL is synthesized into a netlist of gates, and the netlist becomes the physical layout.

![Flow from ISA to RTL, netlist and hardware](images/isa_to_rtl_to_hardware_flow.png)

### L3 - Detailed Description Of Course Content

The assembly code of simple add, multiply and divide programs shows the instruction groups and conventions covered in this course.

#### Pseudo instructions

These make assembly easier to read and write. The assembler replaces them with real instructions.

| Pseudo instruction | Meaning | Real instruction |
|---|---|---|
| `mv a0, s0` | Copy `s0` to `a0` | `addi a0, s0, 0` |
| `li a0, 10` | Load the constant 10 | `addi a0, zero, 10` |
| `ret` | Return from a function | `jalr zero, 0(ra)` |

![Pseudo instructions](images/pseudo_instructions.png)

#### Base integer instructions (RV64I)

This is the basic set that a 64-bit RISC-V processor is built on. Examples are `lui`, `addi`, `auipc`, `jalr`, `lw`, `ld` and `sd`.

![Base integer instructions](images/base_integer_rv64i.png)

#### Multiply extension (RV64M)

This adds integer multiplication and division, such as `mulw` and `divw`.

![Multiply extension](images/multiply_extension_rv64m.png)

#### Floating point extensions (RV64F and RV64D)

RV64F handles 32-bit `float` values and RV64D handles 64-bit `double` values.

| Extension | Precision | Examples |
|---|---|---|
| RV64F | Single | `flw`, `fadd.s`, `fmul.s`, `fdiv.s` |
| RV64D | Double | `fld`, `fsd`, `fcvt.d.s` |

![Floating point extensions](images/floating_point_rv64f_rv64d.png)

#### Application Binary Interface (ABI)

The ABI sets the rules for how functions use registers, so that separately compiled code can work together. This is why the assembly shows names like `a0` and `sp` instead of `x10` and `x2`.

| ABI name | Register | Use |
|---|---|---|
| `zero` | `x0` | Always 0 |
| `ra` | `x1` | Return address |
| `sp` | `x2` | Stack pointer |
| `s0`-`s11` | `x8`, `x9`, `x18`-`x27` | Saved registers |
| `a0`-`a7` | `x10`-`x17` | Function arguments (`a0` and `a1` also hold return values) |

![Application binary interface](images/application_binary_interface.png)

#### Memory allocation and stack pointer

A function reserves stack space by decreasing `sp` and releases it by increasing `sp` again. In between, `sd` and `ld` save and restore registers.

```asm
addi sp, sp, -32     # reserve 32 bytes
sd   ra, 24(sp)      # save the return address
...
ld   ra, 24(sp)      # restore the return address
addi sp, sp, 32      # release 32 bytes
```

![Memory allocation and stack pointer](images/memory_allocation_stack_pointer.png)

---

## RV-D1SK2 - Labwork for RISC-V software toolchain

### L1 - C Program To Compute Sum From 1 to N

This program adds the numbers from 1 to `n`.

```bash
leafpad sum1ton.c &
```

```c
#include <stdio.h>

int main(){
        int i, sum = 0, n = 100;
        for(i=1;i <=n; ++i){
        sum += i;
        }
        printf("Sum of numbers from 1 to %d is %d\n",n,sum);
        return 0;
}
```

![C program sum1ton.c](images/sum1ton_c_program.png)

I first compiled it with the normal `gcc` and ran it on the VM:

```bash
gcc sum1ton.c
./a.out
```

| n | Output |
|---|---|
| 5 | `Sum of numbers from 1 to 5 is 15` |
| 100 | `Sum of numbers from 1 to 100 is 5050` |

![Output for n = 5 and n = 100](images/sum1ton_native_output.png)

### L2 - RISCV GCC compile And Disassemble

Next, I compiled the same program for RISC-V and looked at its assembly code.

| Option | Meaning |
|---|---|
| `-O1`, `-Ofast` | Optimization level |
| `-mabi=lp64` | 64-bit `long` and pointers, 32-bit `int` |
| `-march=rv64i` | Use the RV64I base instructions |
| `-o sum1ton.o` | Name of the output file |

#### Using -O1

```bash
riscv64-unknown-elf-gcc -O1 -mabi=lp64 -march=rv64i -o sum1ton.o sum1ton.c
ls -ltr sum1ton.o
```

![Compiling with -O1](images/01_O1_compile.png)

```bash
riscv64-unknown-elf-objdump -d sum1ton.o | less
```

Typing `/main` inside `less` finds the `main` function.

![Assembly code of main with -O1](images/02_O1_objdump_main.png)

#### Using -Ofast

```bash
riscv64-unknown-elf-gcc -Ofast -mabi=lp64 -march=rv64i -o sum1ton.o sum1ton.c
```

![Compiling with -Ofast](images/03_Ofast_compile.png)

```bash
riscv64-unknown-elf-objdump -d sum1ton.o | less
```

![Assembly code of main with -Ofast](images/04_Ofast_objdump_main.png)

#### Comparison

Each instruction here is 4 bytes long, so:

```text
Number of instructions = (last address - first address) / 4 + 1
```

| | `-O1` | `-Ofast` |
|---|---|---|
| First address of `main` | `0x10184` | `0x100b0` |
| Last address of `main` | `0x101bc` | `0x100dc` |
| Instructions in `main` | **15** | **12** |
| Loop | Present (`addiw`, `bnez`) | Removed |

In both cases, the compiler calculated the answer in advance: `lui a2,0x1` gives 4096, and `addi a2,a2,954` makes it 5050. With `-O1`, an empty countdown loop is left behind. With `-Ofast`, the loop is removed.

### L3 - Spike Simulation And Debug

Spike is a RISC-V simulator, so it can run RISC-V programs without a RISC-V board. `pk` is the proxy kernel, which handles system calls such as printing to the screen.

```bash
spike pk sum1ton.o
```

![Running sum1ton.o on Spike](images/sum1ton_spike_output.png)

The result is 5050, the same as the output of `./a.out`.

#### Debugging

The `-d` option runs the program in debug mode:

```bash
spike -d pk sum1ton.o
```

| Debug command | What it does |
|---|---|
| `until pc 0 100b0` | Runs core 0 until the program counter reaches `100b0`, the start of `main` |
| `reg 0 a2` | Shows the value of register `a2` in core 0 |
| Enter key | Executes one instruction |
| `q` | Quits the debugger |

These are the register values I observed:

| Address | Instruction | Before | After |
|---|---|---|---|
| `100b0` | `lui a2, 0x1` | a2 = `0x0` | a2 = `0x1000` |
| `100b4` | `lui a0, 0x21` | Not checked | a0 = `0x21000` |
| `100b8` | `addi sp, sp, -16` | sp = `0x7f7e9b50` | sp = `0x7f7e9b40` |

- `lui` places a value in the upper bits of a register, starting at bit 12. Here, this is the same as multiplying it by 4096 (`0x1000`).
- `addi sp, sp, -16` reserves 16 bytes on the stack. The calculator confirms it: 2139003728 - 16 = 2139003712, which is `0x7F7E9B40`.

![Debugging with Spike](images/05_Ofast_spike_debug.png)

---

## RV-D1SK3 - Integer number representation

### L1 - 64-bit Number System For Unsigned Numbers

| Unit | Size |
|---|---|
| Byte | 8 bits |
| Word | 4 bytes = 32 bits |
| Doubleword | 8 bytes = 64 bits |

The leftmost bit is the most significant bit (MSB), and the rightmost bit is the least significant bit (LSB).

![Byte, word and doubleword](images/unsigned_64bit_word_doubleword.png)

There are 2<sup>64</sup> different patterns of 64 bits. An unsigned doubleword can therefore hold values from **0 to 2<sup>64</sup> - 1**.

![Unsigned 64-bit range](images/unsigned_64bit_range.png)

### L2 - 64-bit Number System For Signed Numbers

Negative numbers are stored in **two's complement** form. To get the negative of a number, invert all its bits and add 1.

Example with 2, shown in 8 bits to keep it short:

```text
+2        = 00000010
Invert    = 11111101
Add 1     = 11111110 = -2
```

![Two's complement representation](images/signed_twos_complement.png)

The MSB shows the sign: 0 for zero and positive numbers, and 1 for negative numbers. A signed doubleword can hold values from **-2<sup>63</sup> to 2<sup>63</sup> - 1**.

![Signed 64-bit range](images/signed_64bit_range.png)

### L3 - Lab For Signed And Unsigned Numbers

A 64-bit register can hold 2<sup>64</sup> different bit patterns. The range depends on whether they are read as unsigned or signed.

- **Unsigned:** 0 to 2<sup>64</sup> - 1
- **Signed (two's complement):** -2<sup>63</sup> to 2<sup>63</sup> - 1. The MSB is the sign bit (0 = zero or positive, 1 = negative).

#### 1. Unsigned numbers: `unsignedHighest.c`

```bash
vim unsignedHighest.c
```

```c
#include <stdio.h>
#include <math.h>

int main() {
        unsigned long long int max = (unsigned long long int) (pow(2,64) -1);
        printf("highest number represented by unsigned long long int is %llu\n", max);
        return 0;
}
```

Compile and run (repeated after every change):

```bash
riscv64-unknown-elf-gcc -Ofast -mabi=lp64 -march=rv64i -o unsignedHighest.o unsignedHighest.c
spike pk unsignedHighest.o
```

Output: `18446744073709551615`, which is 2<sup>64</sup> - 1.

**Change 1:** Used 2<sup>127</sup> to show that the highest number remains the same.

```c
unsigned long long int max = (unsigned long long int) (pow(2,127) -1);
```

Output: `18446744073709551615`. The value is too big for 64 bits, so it stays at the maximum.

**Change 2:** Used a smaller value that fits in 64 bits.

```c
unsigned long long int max = (unsigned long long int) (pow(2,10) -1);
```

Output: `1023`

**Change 3:** Tried to store a negative number in an unsigned type.

```c
unsigned long long int max = (unsigned long long int) (pow(2,10) * -1);
```

Output: `0`. An unsigned type cannot represent negative numbers.

**Change 4:** Changed to a signed type and `%lld` to represent the negative number.

```c
#include <stdio.h>
#include <math.h>

int main() {
        long long int max = (long long int) (pow(2,10) * -1);
        printf("highest number represented by long long int is %lld\n", max);
        return 0;
}
```

Output: `-1024`

> **Note:** `pow()` returns a `double`. The C standard does not define what happens when a `double` is too large or too small for the integer type. In this setup, the result was limited to the nearest end of the range.

#### 2. Signed numbers: `signedHighest.c`

```bash
vim signedHighest.c
```

**First attempt, using an `(int)` cast:**

```c
#include <stdio.h>
#include <math.h>

int main() {
        long long int max = (int) (pow(2,63) -1);
        long long int min = (int) (pow(2,63) * -1);
        printf("highest number represented by long long int is %lld\n", max);
        printf("lowest number represented by long long int is %lld\n", min);
        return 0;
}
```

```bash
riscv64-unknown-elf-gcc -Ofast -mabi=lp64 -march=rv64i -o signedHighest.o signedHighest.c
spike pk signedHighest.o
```

Output:

```text
highest number represented by long long int is 2147483647
lowest number represented by long long int is -2147483648
```

This is wrong for `long long int`. The `(int)` cast limits the value to 32 bits, so these are the limits of `int`.

**Corrected code, using a `(long long int)` cast:**

```c
#include <stdio.h>
#include <math.h>

int main() {
        long long int max = (long long int) (pow(2,63) -1);
        long long int min = (long long int) (pow(2,63) * -1);
        printf("highest number represented by long long int is %lld\n", max);
        printf("lowest number represented by long long int is %lld\n", min);
        return 0;
}
```

Compiled and run with the same commands. Output:

```text
highest number represented by long long int is 9223372036854775807
lowest number represented by long long int is -9223372036854775808
```

These are the correct 64-bit signed limits, 2<sup>63</sup> - 1 and -2<sup>63</sup>.

#### Output screenshot

This screenshot shows the outputs of both programs, including every change:

![Signed and unsigned number outputs](images/06_signed_unsigned_range.png)

#### Range of each data type

| Data type | Size | Format | Lowest | Highest |
|---|---|---|---|---|
| `int` | 32 bits | `%d` | -2<sup>31</sup> | 2<sup>31</sup> - 1 |
| `unsigned long long int` | 64 bits | `%llu` | 0 | 2<sup>64</sup> - 1 |
| `long long int` | 64 bits | `%lld` | -2<sup>63</sup> | 2<sup>63</sup> - 1 |

---

## Conclusion

- A C program is converted into RISC-V instructions and then into binary, which the hardware executes.
- Using `-Ofast` instead of `-O1` reduced `main` from 15 instructions to 12 by removing an unnecessary loop.
- Spike gave the same output as the native program, and its debug mode showed how each instruction changes the registers.
- The range of a 64-bit number depends on whether it is signed or unsigned, and using the wrong cast gives the wrong limits.

## Credits

The lecture slides are from the VSD RISC-V workshop. The lab screenshots are from my own work.
