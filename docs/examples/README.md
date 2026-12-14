# Example programs

These programs show how an LH5801 program uses CP/M-5801. Each one is a complete source for ASM. The test `examples` assembles and runs them on each `make test`. So the sources and the output below are correct for the current version.

| Program | Shows | Command |
|---|---|---|
| [hello.asm](hello.asm) | The minimum program: a BDOS call and a return | `HELLO` |
| [upcase.asm](upcase.asm) | Reading a console line (function 10), a loop over characters | `UPCASE` |
| [tail.asm](tail.asm) | The command tail at 0080H and the FCB at 005CH, `LOP` loops, subroutines | `TAIL any words` |
| [wc.asm](wc.asm) | Reading a file (functions 15 and 20), 16-bit counters, decimal output | `WC NAME.TYP` |

## Put them on a disk

Stop the emulator. Then copy the sources to drive A: with cpmtools. CP/M text files need CR LF line ends, so `sed` adds a CR to each line:

```bash
cp os/diskdefs build/
for f in hello upcase tail wc; do
  sed 's/$/\r/' docs/examples/$f.asm > build/$f.asm
  (cd build && cpmcp -f cpm5801 a.img $f.asm 0:$f.asm)
done
```

## Assemble and run them

Start CP/M with `make run`. For each program, type:

```
A>ASM WC
A>LOAD WC
A>WC WC.ASM
141 LINES
4050 CHARACTERS
```

The output of the other programs:

```
A>HELLO
Hello from CP/M-5801!

A>UPCASE
Type a line: Hello, World 42!
HELLO, WORLD 42!

A>TAIL report.txt b:x
Tail: [ REPORT.TXT B:X]
First file name: REPORT  .TXT
```

The counts of `WC WC.ASM` include the CR of each line.

## Read them in this order

1. `hello.asm`: the structure of a program, and the call of the BDOS.
2. `upcase.asm`: a console buffer, a compare with the LH5801 carry rule, and the registers that the BDOS does not keep.
3. `tail.asm`: page zero, the `LIN` and `LOP` instructions, and small subroutines.
4. `wc.asm`: a file, records, 16-bit arithmetic in memory, and decimal output.

The [programming guide](../reference/programming.md) explains the BDOS functions and the LH5801 rules that these programs use.

## BASIC programs

These programs are for TBASIC, the [Tiny BASIC](../reference/tbasic.md) interpreter. The test `tbexamples` loads and runs them on each `make test`, with the files as they are here: lines that end with LF only. TBASIC loads such files.

| Program | Shows | Command |
|---|---|---|
| [primes.bas](primes.bas) | The `@` array, `FOR` with `STEP`, `GOSUB`, `PRINT` formats | `TBASIC PRIMES`, then `RUN` |
| [guess.bas](guess.bas) | `INPUT` with a prompt, `RND`, `IF`, `GOTO` | `TBASIC GUESS`, then `RUN` |
| [hanoi.bas](hanoi.bas) | A recursive `GOSUB`, with the `@` array as a stack | `TBASIC HANOI`, then `RUN` |
| [table.bas](table.bas) | Two `FOR` loops, and a `PRINT` that does not end the line | `TBASIC TABLE`, then `RUN` |

Copy them to drive A: with cpmtools, as above. They need no change of the line ends:

```bash
cp os/diskdefs build/
for f in primes guess hanoi table; do
  (cd build && cpmcp -f cpm5801 a.img ../docs/examples/$f.bas 0:$f.bas)
done
```

The output of two of them:

```
A>TBASIC PRIMES

TINY BASIC

OK
>RUN
    2    3    5    7   11   13   17   19   23   29
   31   37   41   43   47   53   59   61   67   71
   73   79   83   89   97

OK
>BYE

A>TBASIC HANOI

TINY BASIC

OK
>RUN
DISKS:3
DISK 1 FROM 1 TO 3
DISK 2 FROM 1 TO 2
DISK 1 FROM 3 TO 2
DISK 3 FROM 1 TO 3
DISK 1 FROM 2 TO 1
DISK 2 FROM 2 TO 3
DISK 1 FROM 1 TO 3
7 MOVES

OK
```

`RND` takes its numbers from the code of TBASIC. So after each start of TBASIC, GUESS selects the same numbers: first 62, then 72.
