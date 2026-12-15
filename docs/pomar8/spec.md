# Pomar-8 language specification

Version 0.1, draft. No compiler exists yet: this page defines the language that the compiler will accept. The [implementation plan](implementation.md) tells how the compiler maps it to the LH5801.

Pomar-8 is a subset of [pomarlang](https://bbodi.github.io/pomarlang/) for 8-bit CPUs, and first of all for the Sharp LH5801 under CP/M-5801. It keeps the parts of pomarlang that cost nothing at run time (the call-site marks, `set`, read-only bindings, errors as values, linear `own` types) and drops the parts that need a large runtime or a 32/64-bit machine (floats, 64-bit `int`, generics, `Map`, growable containers, threads, closures and `#block`).

A Pomar-8 program is also a correct pomarlang program, except where the [differences](#differences-from-pomarlang) table says otherwise.

## Design rules

The LH5801 shapes the language:

| LH5801 property | Consequence in Pomar-8 |
|---|---|
| One 8-bit accumulator (A), three 16-bit pointer registers (X, Y, U), no 16-bit ALU | The integer types are 8 and 16 bits. `int` is 16 bits. A 16-bit operation is two 8-bit operations. |
| No multiply or divide instruction | `*`, `/` and `%` call the runtime, except by a constant power of two |
| No indexed addressing `(X+d)` and no addressing relative to S | Locals and parameters live at fixed addresses (static frames). Recursion is allowed only for `#recursive` functions. |
| No alignment rules | Structs are packed, fields in the order of the declaration |
| Code addresses high byte first; CP/M data low byte first | 16-bit data in memory is low byte first, as in the FCB and the DPB |
| 64 KB of RAM, 54 KB of TPA | No garbage collector, no hidden allocation. One arena takes the free TPA. |

## Source files

A source file has the type `.PM8` and is UTF-8 text with LF or CR LF line ends. A file is a module. Its name (8 characters at most, so that it fits a CP/M name) is the module name.

## Lexical structure

- `//` starts a comment to the end of the line. There are no block comments.
- A newline ends a statement. Inside `( )` and `[ ]`, a newline is a space. A line that starts with `.name` or `then` continues the line above. `;` also separates statements.
- Names: `CamelCase` for a type, an enum variant or an error; `snake_case` for a value, a function, a field or a module; `ALL_CAPS` (two capital letters at least) for a constant. The compiler warns about other forms.
- Keywords: `fn let mut set own if then else while loop for in break continue return struct enum error import pub and or not as orelse none some true false Nothing Never`.
- Directives start with `#`: `#unsafe #recursive #alloc #asm #cast #sizeof #enum_count #embed #stack #inline`.

### Literals

| Form | Example | Type |
|---|---|---|
| Decimal | `1234`, `65_535` | The type that the context needs; `int` (`i16`) without a context |
| Hexadecimal | `0xD7FF`, `0xFF_FF` | The same |
| Binary | `0b1010_0101` | The same |
| Character | `c'A'`, `c'\n'` | `u8` |
| String | `"Try "` | `Str` |
| Raw string | `"""text"""` | `Str`, no escapes, can span lines |
| Boolean | `true`, `false` | `bool` |

A `_` between two digits groups them. A literal must fit its type: `let x: u8 = 300` is an error. Literals joined by operators fold to one constant at compile time.

The escapes in a string or a character: `\n` (LF), `\r` (CR), `\t`, `\0`, `\\`, `\"`, `\'`, `\xHH`. Pomar-8 has no `${...}` interpolation: `println` takes several arguments instead.

## Types

### Scalar types

| Type | Size | Values |
|---|---|---|
| `u8` | 1 | 0 to 255 |
| `i8` | 1 | -128 to 127 |
| `u16`, also `uint` | 2 | 0 to 65 535 |
| `i16`, also `int` | 2 | -32 768 to 32 767 |
| `bool` | 1 | `false` (0), `true` (1) |

There are no floats, and no 32-bit or 64-bit integers in version 0.1.

### Composite types

| Type | Size | Meaning |
|---|---|---|
| `[N]T` | N x size of T | A fixed array, stored inline and copied as a value. N is a constant from 1 to 65 535. |
| `[]T`, also `Slice[T]` | 4 | A read-only view of elements that something else owns: a pointer and a `u16` length |
| `[]mut T`, also `Slice[T, mut]` | 4 | A writable view |
| `Str` | 4 | Read-only text: a pointer and a `u16` length, as `[]u8`. No `$` or 0 at the end. |
| `*T` | 2 | The address of a `T`, read-only through it. Never 0. |
| `*mut T` | 2 | The address of a `T` that can be written through it. Never 0. |
| `?*T`, `?*mut T` | 2 | A pointer or `none`, which is the address 0 |
| `?T` | 1 + size of T | A `T` or `none`, for any other `T` |
| `*fn(T1, T2) -> R` | 2 | The address of a function |
| `T \| E` | size of T | A value or an error (see [Errors](#errors)) |
| `Nothing` | 0 | No value: a function that returns nothing |
| `Never` | 0 | A function that does not return (`os::exit`, `panic`) |

`#sizeof(T)` is the size of `T` in bytes, a constant.

### Structs

```
struct Point { x: i16, y: i16 }              // 4 bytes, packed, x first
pub struct Ship { pub hp: u8, name: Str }     // a field is private to its module unless pub

let p = Point(x = 1, y = 2)                   // every field named, no defaults
pub fn Ship.make(name: Str) -> Ship { return Ship(hp = 100, name = name) }
let s = Ship.make("Nova")                     // a function declared on the type, called through it
```

Fields are separated by a comma or a newline. A struct has no `==`. Compare its fields, or write a function.

### Enums

```
enum Color { Red, Green, Blue }               // one byte: Red = 0, Green = 1, Blue = 2
let c = Color.Green                           // the enum name is always written
let n = u8(c)                                 // the tag: 1
let d = Color(2)                              // the variant with tag 2; panics past Blue in a checked build
let names = [#enum_count(Color)]Str(fill = "")
```

An enum has 256 variants at most. Enums compare with `==` and `!=`. Version 0.1 has no enums with payloads.

### Optionals

```
let mut slot: ?u8 = none
set slot = some(7)                            // or set slot = 7: a T converts to ?T
if let v = slot { println(v) }                // v is the u8
let k = slot orelse 0                         // the value, or a fallback
let p: ?*Ship = none                          // a nullable pointer: 2 bytes, 0 is none
```

An optional compares with `none`, with `some(v)` or with another optional of the same type, never with a bare value: `slot == 7` is an error, `slot == some(7)` is correct.

## Bindings and assignment

```
let x = 1                     // read-only, deeply: nothing reachable through x can be written
let mut y: u16 = 2            // writable
set y = y + 1                 // every write is a set
set y += 1                    // also -= *= /= %= &= |= ^= <<= >>=
```

A local must have an initial value. A `let mut` that the function never changes is an error, as in pomarlang.

### Globals

At the top of a module:

```
let LIMIT = 1000                            // a constant: no memory, folded into the code
let BOARD = LIMIT / 10                      // a constant made of constants
let TABLE = [4]u8[1, 2, 4, 8]               // read-only data in the program
#unsafe let mut ticks: u16 = 0              // a global that changes
#unsafe let mut sieve = [8000]bool(fill = false)
```

A global initializer is made of literals, other constants, operators, conversions, and struct, enum and array literals. No code runs before `main`. A global that changes is `#unsafe let mut`, and each write to it is marked: `#unsafe set ticks += 1`, `fill(#unsafe &mut sieve, true)`. Reads need no mark. So a search for `#unsafe` finds every write to a global.

A global whose initial value is all zeros takes no room in the `.COM` file: the runtime clears it at start.

## Operators

Precedence, from high to low:

| Level | Operators |
|---|---|
| 1 | `.f()` `[i]` `( )` calls, unary `-` and `~` |
| 2 | `*` `/` `%` |
| 3 | `+` `-` |
| 4 | `..` `..=` (ranges, in `for` and `slice` only) |
| 5 | `==` `!=` `<` `<=` `>` `>=` |
| 6 | `not` |
| 7 | `and` |
| 8 | `or` |

The bit operators `&`, `|`, `^`, `<<`, `>>` and `orelse` do not mix with another operator without parentheses: `a & b | c` is an error, `(a & b) | c` is correct. A chain `a < b < c` is an error. A side of `and` or `or` that contains arithmetic is in parentheses: `x == 0 and (i + 1 < n)`.

- The two operands of a binary operator have the same type, after the implicit widenings: `u8` to `u16` and to `i16`, `i8` to `i16`, `T` to `?T`. All other conversions are written.
- `>>` on a signed type is an arithmetic shift. `<<` and `>>` never panic: the bits shifted out are lost.
- `/` and `%` truncate toward 0. A division by zero always panics.
- `Str` compares with `==` and `!=` (same bytes), and with `<`, `<=`, `>`, `>=` (byte order).

### Overflow and conversions

| Build | `+ - *` that overflow | `u8(x)` that does not fit | Index past the end |
|---|---|---|---|
| Checked (the default) | Panic | Panic | Panic |
| `--release` | Wrap | Truncate | Not checked |

`wrapping_add(a, b)`, `wrapping_sub` and `wrapping_mul` wrap in every build. `#cast(u8, x)` keeps the low bits in every build. These are for hashes, checksums and random generators.

This differs from pomarlang, which also checks in release builds: on the LH5801 each check costs code and time, so the release build of a tested program drops them.

## Control flow

```
if n == 0 { ... } else if n < 10 { ... } else { ... }
if done then return                          // then: one statement
let sign = if n < 0 then -1 else 1           // an if with an else is a value

if key == {                                  // compare one value with cases, top to bottom
    c'Y', c'y'   => yes()
    c'0'..=c'9'  => digit(key)
    Key.ESC      => return
    else         => bell()
}

while i < n { ... }
loop { ... }                                 // only break or return leave it
for i in 0..n { }                            // n excluded; i takes the type of the bounds
for i in 0..=255 { }                         // n included: correct up to the largest value of the type
for x in arr { }                             // each element, copied: [N]T, []T, Str (bytes)
for i, x in arr { }                          // with the index, a u16 (u8 when N <= 256)
for mut p in &mut arr { set p.hp = 0 }       // p: *mut T into arr
outer: for i in 0..8 { for j in 0..8 { if hit(i, j) then break outer } }
```

Ranges count up. To count down: `let mut i = n; while i > 0 { set i -= 1; ... }`.

The `if x == { }` cases are literals, constants, ranges and enum variants. A case written twice is an error. `else` is last; it is required unless the cases cover all the values (a `bool`, or every variant of an enum).

## Functions

```
fn area(w: u16, h: u16) -> u16 { return w * h }
area(2, 3)  area(w = 2, h = 3)  area(2, h = 3)     // positional first, then named
fn greet(name: Str, greeting: Str = "hi") { println(greeting, " ", name) }
greet("bob", greeting = "hello")                  // a parameter with a default is passed by name
```

- A function has 16 parameters at most.
- Parameters are read-only. `mut b: Band` is the function's own writable copy. `p: *mut T` lets the function write through `p`.
- `x.f(a)` is `f(x, a)` (the dot call). The compiler looks for `f` in the current module, then in the module that declares the type of `x`: `f.read_byte()` finds `file::read_byte` for a `*mut file::File`. Prefer the dot call when the call has a receiver. Unlike pomarlang, two functions of a module cannot share a name.
- A function can be declared on a type: `fn Ship.make(...)`. It is called as `Ship.make(...)`.
- A function that returns nothing omits `->` or writes `-> Nothing`.
- `#inline fn` is expanded at each call. The compiler warns if such a function is long.

### Call-site marks

Each write that a call can make is visible at the call:

```
fn bump(p: *mut Point) { set p.x += 1 }
fn show(p: *Point) -> i16 { return p.x }

bump(&mut pt)                 // &mut takes the address: pt must be let mut
show(pt)                      // a *T parameter takes the address implicitly
let mut q = &mut pt
bump(mut q)                   // pass an existing *mut on
mut buf.fill(0)               // dot call that writes: the mark is in front of the receiver
close(own f)                  // hand over an own value
```

Fields and indexes dereference automatically: `p.x`, `s[i]` through a `*T`, a `*[N]T` or a `[]T`.

### Recursion

The compiler builds the call graph of the program. A cycle in the graph (a function that calls itself, directly or through others, or through a function pointer) is an error, unless every function in the cycle is declared `#recursive`:

```
#recursive fn hanoi(n: u8, from: u8, to: u8, via: u8) {
    if n == 0 then return
    hanoi(n - 1, from, via, to)
    println("Move disk ", n, " from ", from, " to ", to)
    hanoi(n - 1, via, to, from)
}
```

A `#recursive` function costs more: at each call it saves its frame on the stack and restores it at the return. Its frame (parameters and locals) should be small. The depth is limited by the stack (see [`#stack`](#program-structure)).

### Function pointers

```
fn double(x: i16) -> i16 { return x * 2 }
fn apply(f: *fn(i16) -> i16, x: i16) -> i16 { return f(x) }
struct Command { name: Str, run: *fn() }
let COMMANDS = [2]Command[Command(name = "DIR", run = dir), Command(name = "TYPE", run = type)]
for cmd in COMMANDS { if cmd.name == word then cmd.run() }
```

`#inline`, `extern` and generic built-in functions have no address.

## Errors

```
pub error NotFound
pub error DiskFull
pub error FileError = NotFound | DiskFull      // a set of errors; sets flatten

fn open(name: Str) -> own File | FileError { ... return NotFound ... return f }
fn save(f: *mut File) -> Nothing | DiskFull { ... }  // only fails

let own f = File.open(name) orelse return               // the value, or return the error to the caller
let n = parse_u16(s) orelse 0                           // the value, or a fallback
let n = parse_u16(s) orelse panic("not a number")
check(n) orelse err { println("error: ", err); return }  // handle the error, the block binds it
if let f = File.open(name) { ... } else err { ... }
```

- An error has no payload in Pomar-8. Each error of the program gets a number from 1 to 255.
- A function returns a `T | E` in the registers of `T`, plus the C flag: C clear is a value, C set is an error, with the number in A. So `orelse` costs one branch.
- A value of type `T | E` must be handled: with `orelse`, `if let`, or `return` to a function whose result contains `E`. `let _ = expr` discards it on purpose.
- `orelse return` widens the error to the error set of the function.
- `println` writes an error as its name: `error: NotFound`.
- `main` may return `Nothing | E`. An error prints `error: Name` and ends the program.

## Ownership

An `own struct` must be consumed exactly once on every path: handed over with `own x`, returned, or stored in another own value. The compiler checks it; it costs nothing at run time.

```
pub own struct File { fcb: [36]u8, buf: [128]u8, pos: u8, writing: bool }

let own f = File.open("DATA.TXT") orelse return
let b = mut f.read_byte()                  // a *mut File borrows f
close(own f) orelse return                 // consumes f
```

A binding of an own value is written `let own f = ...` and is writable: `&mut f` lends it. A path that leaves `f` without consuming it is an error: `f is own and not consumed on this path (line 12)`. In `orelse err { ... }` and in an early `return`, an own value in scope must be consumed first. The function that ends an own value calls `#unsafe forget(own x)` after the call that releases it (for example the BDOS close).

## Memory

There is no garbage collector and no hidden allocation. Memory comes from four places:

| Place | What lives there | Lifetime |
|---|---|---|
| Program image | Code, constants, string literals, `let` data | The program |
| Globals | `#unsafe let mut` | The program |
| Frames | The parameters and locals of each function, at fixed addresses | The call; functions that cannot be active at the same time share their frames |
| Arena | Memory taken at run time from the free TPA | Until `reset` |

### The arena

```
import mem

#alloc fn main() {
    let mut heap = #alloc mem::Arena.tpa()       // all the free TPA, between the program and the stack
    let line = mut heap.slice[u8](128)           // a []mut u8 of 128 bytes
    let node = mut heap.new[Node]()              // a *mut Node, zeroed
    let mark = heap.mark()
    work(&mut heap)                              // other functions allocate through *mut mem::Arena
    mut heap.reset(mark)                         // frees everything after mark
    println(heap.free(), " bytes free")
}
```

- `new[T]()` and `slice[T](n)` are the only built-ins that take a type argument. They panic when the arena is full; `try_new[T]()` and `try_slice[T](n)` return `none` instead.
- `Arena.tpa()` is `#alloc`: only an `#alloc` function can call it, with the `#alloc` mark at the call. It can be called once.
- A slice or a pointer into the arena must not be used after a `reset` that frees it. A checked build fills the freed bytes with `0xA5`, so that such a use shows quickly.

### Slices and text

```
let mut buf = [80]u8(fill = 0)
let head = buf.slice(0, 10)            // []u8 over buf[0..10], bounds checked
let mut w = mut buf.slice(10, 20)      // []mut u8
set w[0] = c'X'
let s = Str.from_bytes(buf.slice(0, n))
let t = s.trim()                       // without the spaces at both ends
let c = s[0]                           // a u8
len(s)  s.len()  s.ptr()
```

A slice of a local array cannot be returned or stored in a global: the compiler checks it, as pomarlang does. `Str` has `len`, `slice`, `trim`, `starts_with`, `find(c: u8) -> ?u16`, `parse_u16() -> u16 | BadNumber` and the comparisons. `BadNumber` is a built-in error: the text is empty, has a character that is not a digit, or is over 65 535.

## Modules

```
import con                  // a module of the standard library
import util                 // UTIL.PM8 in the directory of the program
util::clamp(x, 0, 10)
```

A module refers to the names of another module with `module::name`. Only `pub` names are visible from other modules. There is no build file: the compiler starts at the file with `fn main` and reads the modules that it imports. Cyclic imports are an error.

## Low-level code

```
#unsafe fn bdos(func: u8, arg: u16) -> u16 {
    #asm {
        LDA     ({func})
        STA     UL
        LDA     ({arg}+1)
        STA     YH
        LDA     ({arg})
        STA     YL
        SJP     5               // the result is in X
    }
}
```

- `#asm { }` contains LH5801 instructions in the [ASM syntax](../reference/asm-language.md). `{name}` is the address of a parameter, a local or a global. A 16-bit value is in memory low byte first, so its high byte is at `{name}+1`. `//` comments are allowed in the block.
- The result of the function is what the code leaves in A (an 8-bit result) or in X (a 16-bit result, XH the high byte).
- `#asm` is allowed in an `#unsafe fn` only. A call to an `#unsafe fn` is marked: `#unsafe bdos(9, addr)`.
- The asm code can change A, X, Y, U and the flags. It must not change S.
- `#embed("FONT.BIN")` is a `[]u8` with the bytes of the file, in the program image.

## Built-in functions

| Function | Meaning |
|---|---|
| `print(a, b, ...)` | Write the values on the console: integers in decimal, `bool` as `true`/`false`, `Str` as text, an error as its name, an enum as its variant name. 16 arguments at most. |
| `println(a, b, ...)` | The same, then CR LF. `println()` writes CR LF only. |
| `put(c: u8)` | Write one character: `con::put` without the import |
| `panic(msg: Str) -> Never` | Write `panic: msg`, the module and the line, then end the program (warm boot) |
| `assert(cond: bool)` | Panic if `cond` is false, in a checked build. Nothing in `--release`. |
| `len(x)` | The length of a `[N]T` (a constant), a `[]T` or a `Str` |
| `min(a, b)`, `max(a, b)`, `abs(a)` | For the integer types |
| `fill(mut xs, v)`, `copy(mut dst, src)` | Set every element of a `[]mut T`; copy a `[]T` into a `[]mut T` of the same length |
| `contains(xs, v)` | True if the `[]T`, `[N]T` or `Str` contains `v` (a scalar or an enum) |
| `wrapping_add`, `wrapping_sub`, `wrapping_mul` | Integer operations that wrap in every build |
| `forget(own x)` | `#unsafe`: end an own value without a function that consumes it |

To write a `u8` as a character, use `put`. `print(c'A')` writes `65`.

## Program structure

```
// HELLO.PM8
#stack(256)                 // optional: bytes for the stack, 256 by default
fn main() {
    println("Hello from Pomar-8!")
}
```

- The program starts at `fn main()`. `main` takes no parameters; `os::tail()` gives the command tail.
- `#stack(n)`, in the file of `main`, reserves `n` bytes of stack under the top of the TPA. Each call takes 2 bytes; each active call of a `#recursive` function also takes the size of its frame.
- At the end of `main`, or after `os::exit()` or a panic, the program does a warm boot (`JMP 0`).

## Standard library

The library is small and is written in Pomar-8, with `#asm` for the BDOS calls.

### con: the console

| Function | BDOS | Meaning |
|---|---|---|
| `con::put(c: u8)` | 2 | Write a character |
| `con::get() -> u8` | 1 | Wait for a key, echo it |
| `con::key() -> ?u8` | 6 (FFH) | A key if one is ready, else `none`. No echo, no control keys. |
| `con::wait_key() -> u8` | 6 | Wait for a key, without echo |
| `con::ready() -> bool` | 11 | A key is ready |
| `con::read_line(buf: []mut u8) -> Str` | 10 | Read a line with editing into `buf` (255 bytes at most); the result views `buf` |
| `con::crlf()` | 2 | Write CR LF |

### os: CP/M

| Function | Meaning |
|---|---|
| `os::tail() -> Str` | The command tail at 0081H, in uppercase, with its first space |
| `os::exit() -> Never` | Warm boot |
| `os::top() -> u16` | The first address of the BDOS: the address of the jump at 0005H, high byte at 0006H |
| `#unsafe os::bdos(func: u8, arg: u16) -> u16` | Call any BDOS function |

### file: files

```
pub own struct File            // 166 bytes: an FCB, a 128-byte record buffer, a position
pub error BadName
pub error NotFound
pub error DirFull
pub error DiskFull
pub error FileError = BadName | NotFound | DirFull | DiskFull

pub fn File.open(name: Str) -> own File | FileError       // "B:NAME.TYP", BDOS 15
pub fn File.create(name: Str) -> own File | FileError     // deletes an old file, BDOS 19 and 22
pub fn read_byte(f: *mut File) -> ?u8                     // none after the last record, BDOS 20
pub fn write_byte(f: *mut File, b: u8) -> Nothing | DiskFull   // BDOS 21 for each full record
pub fn close(f: own File) -> Nothing | FileError          // writes the last record, BDOS 16
pub fn delete(name: Str) -> Nothing | FileError           // BDOS 19
```

`read_byte` does not stop at the CP/M end of text (1AH, Ctrl-Z): a text reader tests for it. Each record operation sets the DMA address to the buffer of the file (BDOS 26), so that several files can be open at the same time.

### mem: memory

`mem::Arena` and its functions, see [The arena](#the-arena).

## Differences from pomarlang

| pomarlang | Pomar-8 |
|---|---|
| `int` is 64 bits; `i32 i64 u32 u64 f32 f64` | `int` is 16 bits; only `u8 i8 u16 i16 bool` |
| Generics, mutability parameters, `#typeid` | None. Only `new[T]` and `slice[T]` take a type argument. |
| `Array[T]`, `Map[K, V]`, `String`, iterators | None: `[N]T`, slices, `Str` and the arena |
| `mem::Allocator` with handlers, heaps, `Temp` | One `mem::Arena` over the free TPA, with `mark` and `reset` |
| Enums with payloads, `if x as Enum.{ }` | Enums without payloads, `if x == { }` |
| Errors with fields | Errors without fields, numbered 1 to 255 |
| `"text ${x}"` | `print("text ", x)` |
| `#block` functions, closures in builtins (`sort_by`) | None; use a `*fn` |
| Operator overloading, `#decl` / `#impl`, overloading by the first parameter | None |
| Threads, channels | None |
| Overflow and bounds checks in release builds | Checks in the default build only |
| Recursion everywhere | Only in `#recursive` functions |
| C FFI: `extern`, `#library`, `#c_source` | `#asm` in `#unsafe` functions |
| Tests, `fmt`, `api`, LSP | Not in version 0.1 |

## Grammar

A summary in EBNF. `{ x }` is zero or more `x`, `[ x ]` is optional.

```
module      = { import | decl } .
import      = "import" name NL .
decl        = [ "pub" ] ( fn | struct | enum | error | global ) | "#stack" "(" int ")" .
fn          = { "#unsafe" | "#recursive" | "#alloc" | "#inline" } "fn" [ Type "." ] name
              "(" [ param { "," param } ] ")" [ "->" type ] block .
param       = [ "mut" ] name ":" type [ "=" expr ] .
struct      = [ "own" ] "struct" Type "{" [ field { ( "," | NL ) field } ] "}" .
field       = [ "pub" ] name ":" type .
enum        = "enum" Type "{" Variant { "," Variant } "}" .
error       = "error" Type [ "=" Type { "|" Type } ] .
global      = [ "#unsafe" ] "let" [ "mut" ] name [ ":" type ] "=" expr .
type        = name | Type | "*" [ "mut" ] type | "?" type | "[" [ expr ] "]" [ "mut" ] type
            | "*fn" "(" [ type { "," type } ] ")" [ "->" type ] | type "|" Type | module "::" Type .
block       = "{" { stmt } "}" .
stmt        = "let" [ "mut" | "own" ] name [ ":" type ] "=" expr
            | [ "#unsafe" ] "set" lvalue ( "=" | op "=" ) expr
            | "if" cond ( block [ "else" ( block | if ) ] | "then" stmt [ "else" stmt ] )
            | "if" expr "==" "{" { case } "}"
            | [ label ":" ] ( "while" expr block | "loop" block
                            | "for" [ "mut" ] name [ "," [ "mut" ] name ] "in" expr block )
            | "break" [ label ] | "continue" [ label ] | "return" [ expr ]
            | "#asm" "{" asm-lines "}" | expr .
cond        = expr | "let" [ "own" | "mut" ] name "=" expr .
case        = ( "else" | pattern { "," pattern } ) "=>" ( stmt | block ) .
expr        = the operators of the table above, calls, literals,
              "if" expr "then" expr "else" expr,
              expr "orelse" [ name ] ( expr | block | "return" [ expr ] | "break" | "continue" ) .
```
