# Pomar-8 example programs

These programs are written in [Pomar-8](../spec.md). No compiler exists yet, so they are not tested: they show the language, and they will become the first tests of the compiler (see the [implementation plan](../implementation.md#tests)).

| Program | Shows | Command |
|---|---|---|
| [hello.pm8](hello.pm8) | The minimum program | `HELLO` |
| [sieve.pm8](sieve.pm8) | A large local array, `u16` loops, multiply and divide, a default parameter | `SIEVE` |
| [hanoi.pm8](hanoi.pm8) | A `#recursive` function, an error type, `main` that can fail, the command tail | `HANOI`, `HANOI 5` |
| [wc.pm8](wc.pm8) | The `file` module, an own value that must be closed, `orelse return`, a struct result | `WC NAME.TYP` |
| [crack.pm8](crack.pm8) | A complete game: structs and the dot call, slices, `if x == { }`, an error from deep in the program, bit operations | `CRACK`, `CRACK 42` |

CRACK is a port of [utils/crack.asm](../../../utils/crack.asm), with the same dialogue, so that the size and the speed of the generated code can be compared with hand-written assembly.

## Expected output

```
A>HELLO
Hello from Pomar-8!

A>HANOI
Disk 1: A -> C
Disk 2: A -> B
Disk 1: C -> B
Disk 3: A -> C
Disk 1: B -> A
Disk 2: B -> C
Disk 1: A -> C
7 moves.

A>HANOI 12
error: BadCount

A>WC NOFILE.TXT
error: NotFound
```

SIEVE writes the 303 primes below 2000, 10 to a line, then `303 primes below 2000.`
