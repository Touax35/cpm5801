# Pomar-8 implementation plan

This page tells how a compiler for [Pomar-8](spec.md) maps the language to the LH5801 and to CP/M-5801, and in which order to build it. It is a plan: no part of it exists yet.

## Architecture

The first compiler is a cross-compiler written in Python 3, like the other tools of `tools/`. It runs on the host and gives a `.COM` file through the assembler of the build:

```
NAME.PM8 + modules + std/*.PM8
   |  pomar8 (Python)
   v
NAME.ASM   (ASLH5801 syntax, one file, the runtime included)
   |  aslh5801, aslink
   v
NAME.HEX
   |  tools/hex2com.py
   v
NAME.COM   (loaded at 0100H by the CCP)
```

| Pass | Work | Module |
|---|---|---|
| 1. Lexer, parser | Source to syntax tree; the errors with a suggestion for an unknown name | `lexer.py`, `parser.py` |
| 2. Names, types | Modules, scopes, types, widenings, constants folded | `check.py` |
| 3. Rules | `set`, read-only bindings, call-site marks, `#unsafe`, `#alloc`, `own` paths, escaping slices | `rules.py` |
| 4. Call graph | Cycles (recursion), frame overlay, the targets of each `*fn` type | `callgraph.py` |
| 5. Lowering | Syntax tree to a simple IR: three-address operations on static slots | `lower.py` |
| 6. Code | IR to LH5801 assembly, with A, X, Y, U | `gen.py` |
| 7. Peephole | Remove the `STA x` / `LDA x` pairs and the jumps to jumps, shorten the branches | `peep.py` |

The compiler goes to `tools/pomar8/`, the standard library to `tools/pomar8/std/`, the runtime to `tools/pomar8/rt/`, and the tests to `test/pomar8/`.

A native compiler (POMAR8.COM under CP/M) is not in the first version. The cross-compiler keeps it possible: Pomar-8 is small, module names fit the 8.3 names, and a later option `--asm-cpm` can write the source in the subset of ASM.COM (labels of 13 characters at most), so that the last steps can already run under CP/M.

## Memory map of a program

```
0100H   start-up code, then the code of the program and of the runtime
        constants and string literals
        globals with an initial value (in the .COM file)
        globals that start at zero (cleared at start, not in the file)
        frames (the overlay of all the function frames)
        arena: free memory, from here ...
        ... to here
top-n   the stack (#stack, n bytes)
top     the BDOS (the address of the jump at 0005H)
```

## Data representation

| Type | In memory |
|---|---|
| `u8`, `i8`, `bool`, enum | 1 byte |
| `u16`, `i16` | 2 bytes, low byte first (as the CP/M data) |
| Pointer, `*fn` | 2 bytes, low byte first. In a register, the high byte is in XH. |
| `?*T` | As a pointer; 0 is `none` |
| `?T` | 1 tag byte (0 = `none`), then the value |
| `[]T`, `Str` | The pointer, then the `u16` length |
| struct | The fields in order, packed |

## Registers

| Register | Use in the generated code |
|---|---|
| A | The accumulator: all 8-bit arithmetic; an 8-bit result |
| X | The first pointer (element addresses, dereferences); a 16-bit result |
| Y | The second pointer (copies with `TIN`); the BDOS argument |
| U | Loop counter (`LOP` with UL); the BDOS function number |
| S | The hardware stack: return addresses, the saved frames of `#recursive` functions, temporaries with `PSH`/`POP` |

## Static frames

The LH5801 has no indexed addressing and no addressing relative to S. Each access to a local on the stack would cost `LDX S`, `LDI A,#d`, `ADR X`, then `LDA (X)`. So each function has its frame at a fixed address, and a local is a plain address: `LDA (main_count)`.

The compiler builds the call graph. Two functions that cannot be active at the same time (neither calls the other, directly or not) share their frame memory: the frame of a function starts after the frames of all the functions that can call it (the overlay of the 8051 compilers). A program uses as much frame memory as its deepest call chain, not as the sum of its functions.

### A call

The caller evaluates the arguments, then stores them in the frame of the callee, then calls it. If an argument contains a call, the caller first evaluates it into one of its own temporaries.

```
; area(w = width, h = 3)            w and h are u16
        LDA     (main_width)
        STA     (area_w)
        LDA     (main_width+1)
        STA     (area_w+1)
        LDI     A,#3
        STA     (area_h)
        LDI     A,#0
        STA     (area_h+1)
        SJP     area
```

The result comes back in A (8 bits) or in X (16 bits: XH high byte). A larger result (a struct, a `Str`, a `?T`) is written by the callee into a slot whose address the caller gives in a hidden parameter, most often the final variable itself.

### Results that can fail

A `T | E` is returned as `T`, plus the C flag: C clear for a value, C set for an error, with its number in A. The callee sets C with `REC` or `SEC` just before `RTN`. So:

```
; let n = parse(s) orelse return     in a function that returns Nothing | E
        SJP     parse
        BCS     ret_err             ; C set: the error is in A, go up with C set
        LDA     XL                  ; the value, low byte first
        STA     (f_n)
        LDA     XH
        STA     (f_n+1)
```

### Indirect calls

A call through a `*fn` loads the address into X, then calls a runtime routine that jumps to it:

```
__callx: STX    P                   ; jump to X; the callee's RTN returns to the caller
```

A function whose address is taken has a second entry that copies the arguments from a shared block (`__iarg`) into its frame. So the caller of a `*fn` does not need to know the callee.

### #recursive functions

A `#recursive` function keeps a static frame too. At the start it pushes its current frame on the stack; before it returns it pops it back. The arguments of a call to a recursive function go to a separate block (`f_args`), which the function copies into its frame after the save:

```
hanoi:  LDI     XH,#>hanoi_frame    ; save the frame: n bytes
        LDI     XL,#<hanoi_frame
        LDI     UL,#hanoi_size-1
1$:     LIN     X                   ; A = (X), X+1
        PSH     A
        LOP     1$                  ; UL+1 times
        ; copy hanoi_args to hanoi_frame, then the body
        ...
        LDI     XH,#>(hanoi_frame+hanoi_size-1)   ; restore, last byte first
        LDI     XL,#<(hanoi_frame+hanoi_size-1)
        LDI     UL,#hanoi_size-1
2$:     POP     A
        SDE     X                   ; (X) = A, X-1
        LOP     2$
        RTN
```

A result in A or X is kept in `__rv` during the restore.

## Code patterns

An 8-bit compare, `if count < 4 { ... }`. After a compare, C set means no borrow (count >= 4):

```
        LDA     (f_count)
        CPI     A,#4
        BCS     L12                 ; skip the body
        ...
L12:
```

A 16-bit addition, `set total += n`:

```
        LDA     (f_n)
        REC
        ADC     (f_total)
        STA     (f_total)
        LDA     (f_n+1)
        ADC     (f_total+1)
        STA     (f_total+1)
```

An element of a fixed array, `buf[i]` with `i: u8`:

```
        LDI     XH,#>f_buf
        LDI     XL,#<f_buf
        LDA     (f_i)
        ADR     X                   ; X = X + A
        LDA     (X)
```

A loop over bytes, `for c in s` (a `Str`): X takes the pointer, `LIN X` loads and steps, and a 16-bit counter counts the length. `copy` and `fill` use `TIN` and `SIN`.

## Runtime

The runtime is assembly in `tools/pomar8/rt/`. The compiler includes only the routines that the program uses.

| Routine | Work |
|---|---|
| `__start` | Read the BDOS address at 0006H-0007H (high byte first), set S under it, clear the zero globals, set the VEJ vectors, call `main`, then `JMP 0` |
| `__mul8`, `__mul16` | Multiply, by shift and add |
| `__divu8`, `__divu16`, `__divs16` | Divide and remainder; division by zero panics |
| `__shl16`, `__shr16`, `__sar16` | Shifts by a variable count |
| `__cmp_str`, `__copy`, `__fill` | `Str` compare, memory copy and fill |
| `__callx` | Indirect call |
| `__pdec8`, `__pdec16`, `__pstr` | The output of `print` |
| `__panic`, `__overflow`, `__bounds` | Messages with the module and the line, then a warm boot |
| `__arena_*` | `new`, `slice`, `mark`, `reset` |

The most used routines are called with `VEJ` (one byte instead of the three of `SJP`). CP/M-5801 uses none of the vectors FFC0H-FFF4H (the cold boot sets them to a message for an unexpected vector, and DDT uses only FFF6H), so `__start` writes the addresses of up to 27 runtime routines there, at each run. The vectors keep these addresses after the program ends; nothing in CP/M calls them, so this does no harm.

## Tests

The tests of `test/pomar8/` follow the other tests of `make test` (`tools/runtest.sh`): each `NAME.PM8` is compiled, put on a disk image, run in the emulator with `NAME.in`, and its output compared with `NAME.out`. A test that must not compile has a `NAME.err` with the expected message.

The [example programs](examples/README.md) become tests as soon as the compiler accepts them.

## Phases and effort

The estimates are in days of work, for a first complete version.

| Phase | Content | Days | Result |
|---|---|---|---|
| 1. Specification | This page, the [language](spec.md), the [examples](examples/README.md) | done | |
| 2. Front end | Lexer, parser, names, types, constants, errors with suggestions | 8-12 | `pomar8 check` |
| 3. Code generation | Static frames and overlay, u8/u16/i16, structs, arrays, pointers, calls, `if`/`while`/`for`, start-up code | 10-15 | HELLO, SIEVE and CRACK run |
| 4. Runtime and library | Multiply, divide, `print`, `con`, `os`, `mem`, `Str` | 5-8 | |
| 5. Errors and slices | `T \| E`, `orelse`, `?T`, slices, bounds and overflow checks, `#recursive`, `*fn` | 6-10 | WC and HANOI run |
| 6. Rules | `set` and marks, `#unsafe`, `#alloc`, escaping slices | 3-5 | |
| 7. Peephole and VEJ | Smaller and faster code | 5-10 | Size to compare with the hand-written CRACK |
| Total for version 1 | | 37-60 | |
| Later: `own` | The paths of the own values | 4-6 | |
| Later: native compiler | POMAR8.COM under CP/M | 30-60 | |

The order keeps a running program at the end of each phase from phase 3 on: the checks of phase 6 are not needed to run correct programs.

## Open questions

- The code size. A first guess is 2 to 3 times the size of hand-written assembly. Phase 7 measures it on CRACK, which exists in both languages.
- Signed arithmetic. `i16` compares need the V flag (`BVS`, `BVR`) or a test of the sign bits; the runtime must be checked on the Sail model of the CPU.
- `?T` for large `T`. The tag byte before the value can be replaced by a spare value (for example 0 for a `Str` pointer) where the type has one.
