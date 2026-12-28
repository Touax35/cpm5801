# The debugger DDT

DDT loads a program, shows memory and code, and runs the program with breakpoints. It works with LH5801 code.

## Start DDT

```
DDT
DDT NAME.COM
DDT NAME.HEX
```

With a name, DDT reads the file. A `.HEX` file goes to the addresses in the file. Other files go to 0100H. DDT shows `NEXT`, the first address after the file, and `PC`, the address where the program starts. The prompt is `-`. All numbers are hexadecimal.

## A session

The program [HELLO.ASM](../examples/hello.asm) prints a message. Assemble it, and load it into DDT:

```
A>ASM HELLO
A>LOAD HELLO
A>DDT HELLO.COM
DDT-5801 VERS 1.0
NEXT  PC
0180 0100
```

List the code:

```
-L100,109
0100  LDI UL,#09
0102  LDI YH,#01
0104  LDI YL,#0A
0106  SJP 0005
0109  RTN
```

Show the memory with the message:

```
-D100,11F
0100 6A 09 58 01 5A 0A BE 00 05 9A 48 65 6C 6C 6F 20 j.X.Z.....Hello 
0110 66 72 6F 6D 20 43 50 2F 4D 2D 35 38 30 31 21 0D from CP/M-5801!.
```

Run to the call of the BDOS, and look at the registers:

```
-G100,106
*0106
-X
A=00 X=0000 Y=010A U=0009 S=BFFD P=0106 -----
0106  SJP 0005
```

Y holds the address of the message and UL holds the function number 9. The five characters after P are the flags H, V, Z, I and C. A `-` shows a clear flag.

Leave DDT with `G0`.

## Commands

| Command | Action |
|---|---|
| `D`, `Ds`, `Ds,e` | Shows memory: 192 bytes, or from s to e |
| `L`, `Ls`, `Ls,e` | Lists 12 instructions, or from s to e |
| `Ss` | Sets memory from s. Type a byte, Enter to keep the byte, or `.` to stop. |
| `Fs,e,b` | Fills s to e with the byte b |
| `Ms,e,d` | Moves s to e to the address d |
| `Ha,b` | Shows a+b and a-b |
| `G`, `Gs`, `Gs,b`, `Gs,b,c` | Runs from the PC or from s, with up to two breakpoints b and c |
| `X` | Shows the registers and the next instruction |
| `Iname` | Puts a file name into the FCB at 005CH and into the command tail |
| `R` | Reads the file of the last `I` command |
| `G0`, Ctrl-C | Leaves DDT |

## Memory of a program under DDT

DDT runs at C000H. The program has 0100H to BFFFH. DDT changes the jump at 0005H, so a program that reads the top of memory at 0006H stays below DDT.

## Breakpoints

A breakpoint is the instruction `VEJ F6`, one byte, with the vector at FFF6H. Obey these rules:

- Put a breakpoint on the first byte of an instruction only.
- A program under DDT must not use `VEJ F6`.
- At a breakpoint, the Z flag of the program is lost.

## Differences from the DDT of CP/M 2.2

DDT has no command A to assemble, and no commands T and U to trace. Change the source and use ASM. To see each instruction of a program on the host, use the option `--trace` of the emulator.
