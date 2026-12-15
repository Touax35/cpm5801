# Pomar-8

Pomar-8 is a small systems language for 8-bit CPUs, a subset of [pomarlang](https://bbodi.github.io/pomarlang/), first for the LH5801 under CP/M-5801. It keeps what pomarlang checks at compile time (`set` for each write, the marks `&mut`, `mut` and `own` at each call, errors as values, own types) and drops what needs a large machine (64-bit `int`, floats, generics, growable containers, threads).

Status: specification only. No compiler exists yet.

| Page | Contents |
|---|---|
| [Language specification](spec.md) | Types, statements, functions, errors, memory, modules, the standard library, the differences from pomarlang, the grammar |
| [Implementation plan](implementation.md) | The cross-compiler, static frames, the calling convention, the generated LH5801 code, the runtime, the phases and their effort |
| [Example programs](examples/README.md) | HELLO, SIEVE, HANOI, WC and CRACK, a port of the game of `utils/` |

A first look:

```
fn main() {
    let mut total = 0                 // an int: 16 bits
    for i in 1..=10 {
        set total += i * i
    }
    println("Sum of the squares: ", total)
}
```
