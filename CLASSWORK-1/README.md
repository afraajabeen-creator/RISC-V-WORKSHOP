# TL-Verilog on Makerchip: Class Work (19 Dec 2026)

Hands-on session writing digital circuits in **TL-Verilog (Transaction-Level Verilog)** using the **Makerchip** online IDE ([makerchip.com](https://makerchip.com)).

Topics covered: logic gates, adders, multiplexers, constants, bit widths, flip-flops, counters, Fibonacci, two-way counters and pipelines with valid signals.

---

## Table of Contents

1. [About Makerchip and TL-Verilog](#1-about-makerchip-and-tl-verilog)
2. [Code Template](#2-code-template)
3. [Symbols and Syntax Reference](#3-symbols-and-syntax-reference)
4. [Scopes: Separating Signals](#4-scopes-separating-signals)
5. [Logic Gates](#5-logic-gates)
6. [Tracing Signals: Nav-TLV and Diagram](#6-tracing-signals-nav-tlv-and-diagram)
7. [Controlling Simulation Length](#7-controlling-simulation-length)
8. [Bit Width and Truncation](#8-bit-width-and-truncation)
9. [Custom Inputs with cyc_cnt](#9-custom-inputs-with-cyc_cnt)
10. [Half Adder and Full Adder](#10-half-adder-and-full-adder)
11. [Multiplexers](#11-multiplexers)
12. [Constants and Number Formats](#12-constants-and-number-formats)
13. [Sequential Logic: Delay, D Flip-Flop, Counters, Fibonacci](#13-sequential-logic)
14. [Two-Way (Up/Down) Counters](#14-two-way-updown-counters)
15. [Pipelines](#15-pipelines)
16. [Valid Signals (When Conditions)](#16-valid-signals-when-conditions)
17. [Common Errors and Fixes](#17-common-errors-and-fixes)
18. [Code Files](#18-code-files)

---

## 1. About Makerchip and TL-Verilog

**TL-Verilog** is an extension of SystemVerilog that makes hardware design shorter and easier:
- Signals do not need to be declared; their width is written where they are assigned.
- Flip-flops are created automatically using `>>N` (previous-cycle values) or pipeline stages (`@N`).
- Code is organised by **scopes** (`/name`) and **pipelines** (`|name`).

**Makerchip** is a free browser IDE that compiles TL-Verilog with **SandPiper** (TL-Verilog to SystemVerilog) and simulates it with **Verilator**.

| Tab | Purpose |
|---|---|
| EDITOR | Write code |
| NAV-TLV | Expanded code; click a signal to see where it is produced and used |
| LOG | Compiler errors and warnings |
| DIAGRAM | Block diagram generated from code |
| VIZ | Custom visualisation |
| WAVEFORM | Signal values over clock cycles |

---

## 2. Code Template

Every Makerchip program follows this structure:

```
\m5_TLV_version 1d: tl-x.org
\m5
   //use(m5-1.0)
\SV
   m5_makerchip_module
\TLV
   // ---- your TL-Verilog code here ----

   *passed = *cyc_cnt > 40;
   *failed = 1'b0;
\SV
   endmodule
```

| Line | Meaning |
|---|---|
| `\m5_TLV_version 1d: tl-x.org` | Declares the TL-Verilog version |
| `\m5` | Region for M5 macros (preprocessor) |
| `\SV` | Starts a SystemVerilog region |
| `m5_makerchip_module` | Macro that expands to `module top(input clk, input reset, input [31:0] cyc_cnt, output passed, output failed);` |
| `\TLV` | Starts a TL-Verilog region |
| `*passed` | Simulation ends and passes when this becomes 1 |
| `*failed` | Simulation ends and fails when this becomes 1 |
| `endmodule` | Ends the module (must be in an `\SV` region) |

**Indentation rules:** use spaces only, no tabs. Indent 3 spaces under `\TLV` and 3 more for each level (scope, pipeline, stage).

---

## 3. Symbols and Syntax Reference

### TL-Verilog symbols

| Symbol | Name | Example | Meaning |
|---|---|---|---|
| `$` | Pipesignal | `$out` | A TL-Verilog signal |
| `*` | SV signal (star) | `*reset`, `*cyc_cnt` | A SystemVerilog signal (from the module) |
| `/` | Scope (hierarchy) | `/halfadder` | Groups signals; the same name can be reused in different scopes |
| `\|` | Pipeline | `\|stage1` | Defines a pipeline |
| `@N` | Stage | `@1`, `@4` | Pipeline stage; each stage is one clock cycle later |
| `>>N` | Ahead-of (previous value) | `>>1$cnt` | Value of the signal N cycles ago (creates flip-flops) |
| `<<N` | Behind (future value) | `<<1$cnt` | Value N cycles later; cannot be used to define the same signal |
| `?$sig` | When condition | `?$valid` | Signals below are only meaningful when `$sig` = 1 |
| `[M:N]` | Bit range | `$a[7:0]` | Signal width (here 8 bits) |
| `//` | Comment | `// default` | Ignored by the compiler |

### Built-in Makerchip signals

| Signal | Meaning |
|---|---|
| `*clk` | Clock (hidden; drives all flip-flops) |
| `*reset` | 1 for the first few cycles, then 0 forever |
| `*cyc_cnt` | Cycle counter: 0, 1, 2, 3, … |
| `*passed` / `*failed` | Ends the simulation |

**Note:** an assigned `$` signal never gets random values. A `$` signal that is **used but never assigned** gets **random values** every cycle (random stimulus).

### Operators

| Operator | Type | Example | Meaning |
|---|---|---|---|
| `!` | Logical NOT | `!$in` | Inverts a 1-bit value |
| `~` | Bitwise NOT | `~$a` | Inverts every bit |
| `&&` | Logical AND | `$a && $b` | True if both non-zero |
| `&` | Bitwise AND | `$a & $b` | AND of each bit (preferred for gates) |
| `\|\|` | Logical OR | `$a \|\| $b` | True if either non-zero |
| `\|` | Bitwise OR | `$a \| $b` | OR of each bit (preferred for gates) |
| `^` | XOR | `$a ^ $b` | 1 when inputs differ |
| `? :` | Ternary (mux) | `$sel ? $b : $a` | If `$sel` then `$b` else `$a` |
| `==` | Equality | `>>1$cnt == 7` | 1 if equal |
| `+` `-` | Add / subtract | `$a + $b` | Arithmetic (wraps around on overflow) |
| `>>` (after a signal) | Shift right | `$a >> 1` | Shifts bits right (divides by 2) |
| `<<` (after a signal) | Shift left | `$a << 1` | Shifts bits left (multiplies by 2) |

**`$a >> 1` vs `>>1$a`:** with `>>` after the signal it's a bit shift; with `>>N` before the signal (no space) it's the previous-cycle value.

### Number formats

| Format | Example | Value |
|---|---|---|
| `N'dX` | `16'd8` | 16-bit decimal 8 |
| `N'bX` | `8'b101` | 8-bit binary 101 = 5 |
| `N'hX` | `8'hFF` | 8-bit hex FF = 255 |
| `X` | `9` | Unsized decimal (32 bits) |
| `'1` | `'1` | All bits set to 1 (fills any width) |
| `'0` | `'0` | All bits set to 0 |

The waveform shows multi-bit values in **hexadecimal** (`a` = 10, `b` = 11, … `f` = 15).

---

## 4. Scopes: Separating Signals

**Problem:** writing two assignments to the same signal at the top level:

```
\TLV
   $out = !$in;
   $out = $a && $b;
```

A signal can only have **one** assignment, so only one `$out` appears and the LOG shows an error.

![Only one out](images/01_only_one_out_conflict.png)

**Fix:** put each circuit inside its own **scope** (`/name`). Now there are two different signals: `/inv$out` and `/and$out`.

```
\TLV
   /inv
      $out = !$in;
   /and
      $out = $a && $b;
```

![Separating outputs with scopes](images/02_separating_outputs_with_scopes.png)

---

## 5. Logic Gates

`$a`, `$b` and `$in` are not assigned, so Makerchip drives them with random values.

```
\TLV
   /inv
      $out = !$in;
   /and
      $out = $a && $b;
   /nand
      $out = !($a && $b);
   /or
      $out = $a || $b;
   /nor
      $out = !($a || $b);
   /xor
      $out = ($a ^ $b);
   /xnor
      $out = !($a ^ $b);
```

### Truth table

| a | b | AND | NAND | OR | NOR | XOR | XNOR |
|---|---|---|---|---|---|---|---|
| 0 | 0 | 0 | 1 | 0 | 1 | 0 | 1 |
| 0 | 1 | 0 | 1 | 1 | 0 | 1 | 0 |
| 1 | 0 | 0 | 1 | 1 | 0 | 1 | 0 |
| 1 | 1 | 1 | 0 | 1 | 0 | 0 | 1 |

NOT: `out = !in` (0 → 1, 1 → 0).

![All logic gates](images/03_all_logic_gates.png)

---

## 6. Tracing Signals: Nav-TLV and Diagram

- **NAV-TLV** shows the expanded code. Clicking a signal highlights where it is **produced** and where it is **consumed**, and highlights it in the waveform.
- **DIAGRAM** shows each scope as a box and signals as blocks, with arrows from producer to consumer (e.g. `$in → $out`).

![Nav-TLV signal tracing](images/04_nav_tlv_signal_tracing.png)

![Diagram signal tracing](images/05_diagram_signal_tracing.png)

---

## 7. Controlling Simulation Length

The simulation stops when `*passed` becomes 1.

```
   *passed = *cyc_cnt > 4;   // stops after cycle 4 (default example uses 40)
   *failed = 1'b0;
```

Changing 40 to 4 makes the waveform much shorter.

![Passed at cycle 4](images/06_passed_at_cycle_4.png)

---

## 8. Bit Width and Truncation

A signal with no range is **1 bit** wide. If a larger value is assigned, only the lowest bit is kept.

```
\TLV
   /invmine
      $in1 = 2;
      $out = !$in1;
```

- 2 in binary is `10`.
- `$in1` is 1 bit, so it keeps only the last bit: `0`.
- `$out = !0 = 1`.

Result: `$in1` = 0 and `$out` = 1. The extra bits are **dropped**.

![Bit truncation](images/07_bit_truncation_invmine.png)

---

## 9. Custom Inputs with cyc_cnt

Instead of random inputs, signals can be driven from the cycle counter.

```
\TLV
   /addmine
      $in1[2:0] = *cyc_cnt[2:0];
      $in2[2:0] = 5;
      $out[3:0] = $in1 + $in2;
```

- `$in1` counts 0 → 7 repeatedly (3 bits).
- `$in2` is fixed at 5.
- `$out` is 4 bits, so it holds the carry: 5, 6, 7, 8, 9, a, b, c (5 to 12).

![Custom input addmine](images/08_custom_input_addmine.png)

### Why individual cyc_cnt bits make good test inputs

**Bit k of a counter flips every 2^k cycles.**

| Bit | Flips every | Pattern |
|---|---|---|
| `*cyc_cnt[0]` | 1 cycle | 0 1 0 1 0 1 … |
| `*cyc_cnt[1]` | 2 cycles | 0 0 1 1 0 0 1 1 … |
| `*cyc_cnt[2]` | 4 cycles | 0 0 0 0 1 1 1 1 … |
| `*cyc_cnt[4]` | 16 cycles | 16 zeros, 16 ones, … |

Using bits 0, 1 and 2 as three inputs steps through every combination: 000, 001, …, 111.

---

## 10. Half Adder and Full Adder

### Half adder

Adds two 1-bit inputs.

- **Sum** = a XOR b
- **Carry** = a AND b

```
\TLV
   /halfadder
      $a = *cyc_cnt[0];
      $b = *cyc_cnt[1];
      $sum = $a ^ $b;
      $carry = $a & $b;
```

| a | b | sum | carry |
|---|---|---|---|
| 0 | 0 | 0 | 0 |
| 1 | 0 | 1 | 0 |
| 0 | 1 | 1 | 0 |
| 1 | 1 | 0 | 1 |

### Full adder

Adds three 1-bit inputs (a, b and carry-in c).

- **Sum** = a ⊕ b ⊕ c
- **Carry** = ab + bc + ca

```
\TLV
   /fulladder
      $a = *cyc_cnt[0];
      $b = *cyc_cnt[1];
      $c = *cyc_cnt[2];
      $sum = $a ^ $b ^ $c;
      $carry = ($a & $b) | ($b & $c) | ($c & $a);
```

| c | b | a | sum | carry |
|---|---|---|---|---|
| 0 | 0 | 0 | 0 | 0 |
| 0 | 0 | 1 | 1 | 0 |
| 0 | 1 | 0 | 1 | 0 |
| 0 | 1 | 1 | 0 | 1 |
| 1 | 0 | 0 | 1 | 0 |
| 1 | 0 | 1 | 0 | 1 |
| 1 | 1 | 0 | 0 | 1 |
| 1 | 1 | 1 | 1 | 1 |

![Half adder, full adder and mux](images/09_half_adder_full_adder_mux.png)

---

## 11. Multiplexers

A **multiplexer (mux)** selects one of several inputs using a select signal. In TL-Verilog a 2:1 mux is written with the **ternary operator** `? :`.

### 2:1 mux

```
\TLV
   /mux
      $a = *cyc_cnt[0];
      $b = *cyc_cnt[1];
      $sel = *cyc_cnt[2];
      $y = $sel ? $b : $a;
```

| sel | y |
|---|---|
| 0 | a |
| 1 | b |

### Priority mux (chained ternary)

```
\TLV
   /side_mux
      $out[7:0] =
         $sel[0]
            ? $case0[7:0] :
         $sel[1]
            ? $case1[7:0] :
         //default
            $default[7:0];
```

Conditions are checked **top to bottom**. The first true one wins:

| sel[1] | sel[0] | out |
|---|---|---|
| x | 1 | case0 |
| 1 | 0 | case1 |
| 0 | 0 | default |

`$sel`, `$case0`, `$case1` and `$default` are unassigned, so they get random values.

![Mux, side mux and constants](images/10_mux_side_mux_consts.png)

---

## 12. Constants and Number Formats

```
\TLV
   /consts
      $eight[15:0] = 16'd8;
      $five[7:0] = 8'b101;
      $nine[31:0] = 9;
      $ones[7:2] = '1;
```

| Signal | Width | Value | Waveform |
|---|---|---|---|
| `$eight` | 16 bits | decimal 8 | 8 |
| `$five` | 8 bits | binary 101 | 5 |
| `$nine` | 32 bits | unsized 9 | 9 |
| `$ones` | 6 bits (7 down to 2) | all ones (`111111`) | 3f |

**Tip:** match the literal width to the signal width (`8'b101` for an 8-bit signal, not `7'b101`).

---

## 13. Sequential Logic

### Combinational vs sequential

| Combinational | Sequential |
|---|---|
| Output depends only on current inputs | Output depends on current **and past** values |
| No memory | Has memory (flip-flops) |
| Gates, adders, mux | Flip-flops, counters, Fibonacci |
| No `>>` | Uses `>>1`, `>>2`, … |

`>>1$x` = the value of `$x` one clock cycle ago. Makerchip inserts a **flip-flop** for each `>>1`.

### 13.1 One-cycle delay (shiftright scope)

```
\TLV
   /shiftright
      $a[3:0] = 5;
      $out[3:0] = >>1$a;
```

`$out` is `$a` delayed by one cycle, so it is 5 (from cycle 1 onward). This is a **delay**, not a bit shift. For a real right shift, use `$a >> 1` (5 = `0101` → `0010` = 2).

### 13.2 D flip-flop

Captures input **d** at each clock edge and holds it for the next cycle.

```
\TLV
   /dff
      $d = *cyc_cnt[2];
      $q = >>1$d;
```

| Cycle | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 |
|---|---|---|---|---|---|---|---|---|---|---|
| d | 0 | 0 | 0 | 0 | 1 | 1 | 1 | 1 | 0 | 0 |
| q | ? | 0 | 0 | 0 | 0 | 1 | 1 | 1 | 1 | 0 |

`q` is `d` shifted one cycle to the right.

**Note:** if `d` toggles every cycle (`*cyc_cnt[0]`), `q` looks like the inverse of `d`. That is still correct, because `q` is always the previous `d`.

Equivalent Verilog:

```verilog
always @(posedge clk) q <= d;
```

### 13.3 Counter

```
\TLV
   /counter
      $reset = *reset;
      $cnt[4:0] = $reset ? 0 : (>>1$cnt + 1);
```

- On reset, `cnt` = 0.
- Otherwise, `cnt` = previous `cnt` + 1.
- 5 bits, so it counts 0 to 31 and then wraps to 0 (overflow).

Equivalent Verilog:

```verilog
always @(posedge clk)
   if (reset) cnt <= 0;
   else       cnt <= cnt + 1;
```

### 13.4 Counter with limit

```
\TLV
   /counterlimit
      $cnt[2:0] = (>>1$cnt == 6) ? 0 : (>>1$cnt + 1);
```

Counts 0, 1, 2, 3, 4, 5, 6, 0, 1, … The comparator `== 6` resets the count after 6. (Adding `*reset ? 0 :` in front is recommended for a known starting value.)

### 13.5 Fibonacci series

Each number = sum of the previous two: 1, 1, 2, 3, 5, 8, 13, 21, …

```
\TLV
   /fib
      $reset = *reset;
      $num[31:0] = $reset ? 1 : >>1$num + >>2$num;
```

| Part | Meaning |
|---|---|
| `$reset ? 1` | During reset, `num` = 1 (gives the starting 1, 1) |
| `>>1$num` | Previous number |
| `>>2$num` | Number before that |
| `[31:0]` | 32 bits, because Fibonacci numbers grow fast |

| Cycle | reset | >>2$num | >>1$num | num |
|---|---|---|---|---|
| 0 | 1 | – | – | 1 |
| 1 | 1 | – | 1 | 1 |
| 2 | 0 | 1 | 1 | 2 |
| 3 | 0 | 1 | 2 | 3 |
| 4 | 0 | 2 | 3 | 5 |
| 5 | 0 | 3 | 5 | 8 |
| 6 | 0 | 5 | 8 | 13 (d) |

**Why reset is needed:** without it, the first values are unknown, and unknown + unknown stays unknown. Makerchip holds `*reset` high for several cycles, so `num` shows 1 for those cycles and then 2, 3, 5, 8, …

**Important:** if `$reset` is used but the line `$reset = *reset;` is deleted, `$reset` becomes an unassigned signal with **random values**, and the series keeps restarting. Either keep that line or use `*reset` directly.

![Shift, D flip-flop, Fibonacci and counters](images/11_shift_dff_fib_counters.png)

---

## 14. Two-Way (Up/Down) Counters

### Model 1: bounces between 0 and 7

Target sequence: **0 1 2 3 4 5 6 7 6 5 4 3 2 1 0 1 …**

The count alone cannot tell the direction (6 could go to 7 or to 5), so a second signal, **`$up`**, remembers the direction.

```
\TLV
   /twowaycounter
      $up = *reset ? 1 :
            (>>1$cnt == 7) ? 0 :
            (>>1$cnt == 0) ? 1 :
                             >>1$up;
      $cnt[2:0] = *reset ? 0 :
                  $up ? >>1$cnt + 1 :
                        >>1$cnt - 1;
```

**`$up` (direction):**
1. On reset, `up` = 1 (start going up).
2. If the last count was 7, `up` = 0 (turn down).
3. If the last count was 0, `up` = 1 (turn up).
4. Otherwise, keep the previous direction (`>>1$up`).

**`$cnt` (count):**
1. On reset, `cnt` = 0.
2. If `up`, `cnt` = previous + 1.
3. Otherwise, `cnt` = previous − 1.

| >>1$cnt | $up | cnt |
|---|---|---|
| reset | 1 | 0 |
| 0 | 1 | 1 |
| … | 1 | … |
| 6 | 1 | 7 |
| 7 | **0** (turn) | 6 |
| … | 0 | … |
| 1 | 0 | 0 |
| 0 | **1** (turn) | 1 |

Using `<<1$cnt` (a future value) to define `$cnt` is invalid. A signal cannot depend on its own future.

### Model 2: direction from the cycle counter

```
\TLV
   /twowaycountertwo
      $up_down = *cyc_cnt[4];
      $count[3:0] = *reset ? 0 :
                    $up_down ? (>>1$count + 1) :
                               (>>1$count - 1);
```

- `*cyc_cnt[4]` flips every 16 cycles: 0 for 16 cycles (count down), then 1 for 16 cycles (count up).
- It starts by counting **down** from 0, and in 4 bits **0 − 1 wraps to 15** (`0000 − 0001 = 1111`).
- Result: f, e, d, … 1, then 1, 2, 3, … (down, then up).
- To count up first, use `$up_down = !*cyc_cnt[4];`.

| | Model 1 | Model 2 |
|---|---|---|
| Direction decided by | the count (turns at 7 and 0) | the cycle counter (every 16 cycles) |
| Wraps around | No | Yes |

![Two-way counters](images/12_two_way_counters.png)

---

## 15. Pipelines

A **pipeline** splits a computation into **stages**, each one clock cycle apart, like an assembly line. Each stage does a small part per cycle, allowing a faster clock and a new input every cycle.

```
\TLV
   $reset = *reset;
   |stage1
      @1
         $a[7:0] = 1;
         $b[7:0] = 2;
      @4
         $sum[8:0] = $a + $b;
```

| Part | Meaning |
|---|---|
| `\|stage1` | Pipeline named `stage1` |
| `@1` | Stage 1: `$a` and `$b` are produced |
| `@4` | Stage 4: `$sum` is computed (3 cycles later) |
| `$sum[8:0]` | 9 bits, because 8-bit + 8-bit can carry into bit 8 |

Makerchip **automatically inserts flip-flops** to carry `$a` and `$b` from stage 1 to stage 4:

```
 @1        @2        @3        @4
 a ──►[FF]──►[FF]──►[FF]──► a ─┐
                               ├─► + ──► sum
 b ──►[FF]──►[FF]──►[FF]──► b ─┘
```

In the waveform, `@4$sum` is **0** at first (stage flip-flops still empty) and then **3** (= 1 + 2). Signal names show their stage: `@1$a`, `@4$sum`; `@0` is the default stage outside pipelines.

![Pipeline adder stage 1 to 4](images/13_pipeline_adder_stage1_to_stage4.png)

---

## 16. Valid Signals (When Conditions)

`?$valid` is a **when condition**: signals under it are only computed (and meaningful) when `$valid` = 1. Real designs use it to mark which data in the pipeline is real (a valid **transaction**) and to save power by not computing garbage.

```
\TLV
   $reset = *reset;
   |stage1
      @1
         $a[7:0] = 1;
         $b[7:0] = 2;
         $valid = 1;      // change to 0 to see the difference
      ?$valid
         @2
            $sum[8:0] = $a + $b;
```

### valid = 1

`$sum` is computed: **3**. In the diagram, `$valid` travels from @1 to @2 alongside `$a` and `$b` and gates `$sum`.

![valid = 1 waveform](images/14_valid1_waveform.png)

![valid = 1 diagram](images/15_valid1_diagram.png)

### valid = 0

`$sum` is **not** computed. The waveform shows it as 0 / invalid (greyed out) because the value is don't-care.

![valid = 0 waveform](images/16_valid0_waveform.png)

![valid = 0 diagram](images/17_valid0_diagram.png)

---

## 17. Common Errors and Fixes

| Error / symptom | Cause | Fix |
|---|---|---|
| `couldn't find '=' to delimit left- and right-hand sides` | No spaces around `=` (e.g. `$out=!$in;`) | Write `$out = ! $in;` |
| `Signal $x is used but never assigned` | Signal has no assignment | Assign it, or accept random stimulus (warning only) |
| Only one `$out` in waveform | Same signal assigned twice | Use separate scopes (`/inv`, `/and`, …) |
| Indentation errors | Wrong number of spaces or tabs | 3 spaces per level, no tabs |
| Width mismatch warning | e.g. `$five[7:0] = 7'b101;` | Match widths: `8'b101` |
| Value unexpectedly 0 | Large value in a 1-bit signal (truncation) | Add a range: `$in1[1:0] = 2;` |
| Signal toggles randomly | Uses `$reset` without `$reset = *reset;` | Assign it, or use `*reset` |
| Counter shows X / unknown | No reset value | Add `*reset ? 0 :` |
| `endmodule` error | Missing `\SV` before it | Add `\SV` on the line above `endmodule` |
| Spacing issues | e.g. `$case1[7:0]:` or `^$c` | Add spaces around operators |

---

## 18. Code Files

| File | Contents |
|---|---|
| [`code/01_gates_adders_mux.tlv`](code/01_gates_adders_mux.tlv) | Gates, addmine, half adder, full adder, mux, side mux, constants |
| [`code/02_sequential_circuits.tlv`](code/02_sequential_circuits.tlv) | Delay, D flip-flop, Fibonacci, counters, two-way counters |
| [`code/03_pipeline_valid.tlv`](code/03_pipeline_valid.tlv) | Pipeline adder and valid signal |

---

## Tools

- [Makerchip IDE](https://makerchip.com): browser-based TL-Verilog IDE
- SandPiper: TL-Verilog to SystemVerilog compiler
- Verilator: SystemVerilog simulator
