# Tutorial 3: Find errors with DDT

DDT is the debugger of CP/M-5801. It loads a program into memory, shows its code, and runs it. It can stop the program at an address that you choose. Such an address is a breakpoint. In this tutorial, you use DDT on `HI.COM` from [tutorial 2](02-first-program.md). The program prints `Hello!`.

DDT reads and writes all numbers in hexadecimal. Its prompt is `-`.

## Load the program

```
A>DDT HI.COM
DDT-5801 VERS 1.0
NEXT  PC
0180 0100
```

DDT loaded the file at 0100H. `NEXT` is the first address after the file, rounded to a full record. `PC` is the address where the program starts.

## List the code

The command `L` lists the code as LH5801 instructions. Give the first and the last address:

```
-l100,10a
0100  LDI UL,#09
0102  LDI YH,#01
0104  LDI YL,#0A
0106  SJP 0005
0109  RTN
010A  LDI XH,#65
```

The first five lines are the program. At 010AH, the text `Hello!` starts. DDT does not know that it is text, so it lists the bytes as instructions.

## Show memory

The command `D` shows memory in hexadecimal and as characters:

```
-d100,11f
0100 6A 09 58 01 5A 0A BE 00 05 9A 48 65 6C 6C 6F 21 j.X.Z.....Hello!
0110 0D 0A 24 00 00 00 00 00 00 00 00 00 00 00 00 00 ..$.............
```

## Stop at a breakpoint

The command `G` runs the program. `G100,109` starts at 0100H and stops at the breakpoint 0109H, before the instruction `RTN`:

```
-g100,109
Hello!
*0109
```

`*0109` tells you that the program stopped at 0109H.

Put a breakpoint only on the first byte of an instruction. The instruction `SJP 0005` uses the addresses 0106H, 0107H and 0108H. A breakpoint at 0107H or 0108H changes the address of the call, and the program jumps to a wrong address.

## Look at the registers

The command `X` shows the registers of the program and the next instruction:

```
-x
A=00 X=0000 Y=010A U=0112 S=BFFD P=0109 H---C
0109  RTN
```

- `Y=010A` is the address of the message, which the program put in Y.
- `U=0112` is the address of the `$` after the message. The BDOS left it in U.
- `S` is the stack pointer, and `P` is the program counter.
- The last field shows the flags H, V, Z, I and C. A letter shows a flag that is set. A `-` shows a flag that is clear.

## Continue the program

`G` without an address continues from the program counter:

```
-g

A>
```

The program executed `RTN` and went back to CP/M.

## Change the program in memory

You can also start DDT without a file, and load the file with the commands `I` and `R`. `I` gives the file name, and `R` reads the file:

```
A>DDT
DDT-5801 VERS 1.0

-IHI.COM

-R
NEXT  PC
0180 0100
```

The command `S` sets memory. DDT shows the address and the old byte. Type a new byte, or push Enter to keep the old byte. A dot ends the command. Change the letter `e` (65H) at 010BH to `a` (61H):

```
-S10B
010B 65 61
010C 6C .

-D100,11F
0100 6A 09 58 01 5A 0A BE 00 05 9A 48 61 6C 6C 6F 21 j.X.Z.....Hallo!
0110 0D 0A 24 00 00 00 00 00 00 00 00 00 00 00 00 00 ..$.............

-G100
Hallo!

A>
```

The change is in memory only. The file `HI.COM` does not change. To keep the change, use `SAVE` immediately after DDT ends: `SAVE 1 HI2.COM`.

## Leave DDT

Type `G0`, or push Ctrl-C at the prompt. Both do a warm boot.

## How DDT works

DDT puts itself at C000H, above the program. A program in DDT has the memory from 0100H to BFFFH. A breakpoint is the one-byte instruction `VEJ F6` at the address of the breakpoint. After the stop, DDT puts back the original bytes. The [utility reference](../reference/utilities.md#ddt) gives all the commands.

## Next

[Tutorial 4](04-files-and-disks.md): copy files, use the hard disk, and run batch jobs.
