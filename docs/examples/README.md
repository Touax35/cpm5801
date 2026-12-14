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
