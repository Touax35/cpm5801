# Utility reference

The utilities are programs (`.COM` files) on the system disk. Each one is LH5801 code. DUMP is a translation of the DUMP of Digital Research. TBASIC is a translation of Palo Alto Tiny BASIC for the 8080. The other utilities are new programs. They have the commands and the messages of their CP/M 2.2 versions, with the differences that this page gives.

| Program | Use |
|---|---|
| [ASM](#asm) | Assembles an LH5801 source file |
| [CRACK](#crack) | A game |
| [DDT](#ddt) | Debugs programs |
| [DUMP](#dump) | Shows a file in hexadecimal |
| [ED](#ed) | Edits text files |
| [LOAD](#load) | Makes a `.COM` file from a `.HEX` file |
| [PIP](#pip) | Copies files and devices |
| [STAT](#stat) | Shows and sets the status of disks and files |
| [SUBMIT](#submit) | Runs the commands of a file |
| [TBASIC](#tbasic) | Runs programs in Tiny BASIC |

## ASM

ASM is a two-pass assembler for LH5801 code. In the first pass, it finds the values of the labels. In the second pass, it writes the code.

```
ASM NAME
ASM NAME.shp
```

ASM reads `NAME.ASM`. It writes `NAME.HEX`, the code in Intel HEX format, and `NAME.PRN`, the listing. The three letters after the dot select the drives:

| Letter | Selects | Values |
|---|---|---|
| s | The drive of `NAME.ASM` | `A` to `P` |
| h | The drive of `NAME.HEX` | `A` to `P`, or `Z` for no HEX file |
| p | The drive of `NAME.PRN` | `A` to `P`, `X` for the console, or `Z` for no listing |

Without the letters, all three files are on the drive of the name. For example, `ASM PROG.BZX` reads `B:PROG.ASM`, writes no HEX file, and types the listing on the console.

At the end, ASM shows the next free address, the number of errors and `END OF ASSEMBLY`. During the second pass, ASM types each line with an error on the console.

The [ASM language reference](asm-language.md) gives the syntax of the source.

Messages:

| Message | Cause |
|---|---|
| `NO SOURCE FILE` | `NAME.ASM` does not exist, or the command has no name |
| `NO DIRECTORY SPACE` | The directory of the destination disk is full |
| `DISK FULL` | The destination disk is full |
| `SYMBOL TABLE OVERFLOW` | The source has too many labels for the memory |

## CRACK

```
CRACK
CRACK seed
```

A code-breaking game. A safe opens with a combination of 4 different digits. You have 10 tries. After each try, the lock shows a `+` for each correct digit in the correct place. It shows a `-` for each correct digit in the wrong place. Push Q to give up and Ctrl-C to leave.

The decimal number `seed` selects the combinations. The same seed gives the same games. Without a seed, the combinations depend on the time that you take to push the keys.

## DDT

DDT is a debugger. It loads a program, shows memory and code, and runs the program with breakpoints.

```
DDT
DDT NAME.COM
DDT NAME.HEX
```

With a file name, DDT reads the file. A `.HEX` file goes to its addresses. Any other file goes to 0100H. DDT then shows `NEXT` (the first address after the file) and `PC` (the start address).

DDT shows the prompt `-`. All numbers are hexadecimal. The commands:

| Command | Action |
|---|---|
| `D` | Shows 192 bytes of memory, from the last address |
| `Ds` / `Ds,e` | Shows memory from s, or from s to e |
| `L` | Lists 12 instructions as LH5801 code, from the last address |
| `Ls` / `Ls,e` | Lists from s, or from s to e |
| `Ss` | Sets memory from s. DDT shows each address and its byte. Type a new byte, push Enter to keep the byte, or type `.` to stop. |
| `Fs,e,b` | Fills the memory from s to e with the byte b |
| `Ms,e,d` | Moves the memory from s to e to the address d |
| `Ha,b` | Shows the sum a+b and the difference a-b |
| `G` | Runs the program from its PC |
| `Gs` | Runs the program from s |
| `Gs,b` / `Gs,b,c` | Runs from s and stops at the breakpoint b, or at b or c. `G,b` starts from the PC. |
| `X` | Shows the registers A, X, Y, U, S, P, the flags H V Z I C, and the next instruction |
| `Iname` | Puts a file name in the FCB at 005CH and in the command tail at 0080H |
| `R` | Reads the file of the last `I` command |
| `G0` or Ctrl-C | Leaves DDT with a warm boot |

When the program stops at a breakpoint, DDT shows `*` and the address.

Differences from the DDT of CP/M 2.2:

- DDT has no commands A (assemble) and T and U (trace). Use ASM to assemble.
- DDT runs at C000H. The program has the memory from 0100H to BFFFH.
- DDT changes the jump at 0005H, so that a program in DDT does not use the memory of DDT.
- A breakpoint is the instruction `VEJ F6`. It uses one byte and the vector at FFF6H. Put a breakpoint only on the first byte of an instruction. At a breakpoint, the Z flag of the program is lost.

## DUMP

```
DUMP NAME.TYP
```

Shows a file in hexadecimal, 16 bytes on each line. The first column is the position in the file. Push any key to stop DUMP. If the file does not exist, DUMP shows `NO INPUT FILE PRESENT ON DISK`.

## ED

ED edits a text file, one line at a time.

```
ED NAME.TYP
```

ED copies the file to `NAME.$$$`. At the end, `NAME.$$$` becomes `NAME.TYP`, and the old file becomes `NAME.BAK`. If the file does not exist, ED shows `NEW FILE`.

ED keeps a part of the file in memory, in the buffer. A pointer is at a position in the buffer. ED shows the prompt `*`. You can type more than one command on a line.

In the commands, n is a number. If you do not give n, it is 1. `#` is 65535, which means "all". `-n` goes back. The commands:

| Command | Action |
|---|---|
| `nA` | Appends n lines of the file to the buffer. `#A` appends the full file. |
| `nW` | Writes n lines from the start of the buffer to the new file |
| `B` / `-B` | Moves the pointer to the start / to the end of the buffer |
| `nC` | Moves the pointer n characters |
| `nD` | Deletes n characters |
| `nL` | Moves the pointer n lines. `0L` moves to the start of the line. |
| `nK` | Kills (deletes) n lines |
| `nT` | Types n lines. `0T` types from the start of the line to the pointer. |
| `nP` | n times: moves the pointer 23 lines forward and types 23 lines. `0P` types 23 lines without a move. |
| `I` | Inserts lines until Ctrl-Z. `Itext^Z` inserts the text on the command line. |
| `nFtext` | Finds the text n times. The text ends at Ctrl-Z or at the end of the line. |
| `nSold^Znew` | Substitutes new for old n times |
| `E` | Ends ED: writes the buffer and the rest of the file, then renames the files |
| `H` | Writes the file as `E` does, then starts again on the new file |
| `Q` | Quits without a change to the file. ED asks `Q-(Y/N)?` first. |

If a command cannot finish, ED shows `BREAK "x" AT c` and ignores the rest of the line. c is the command. x is the cause: `#` (text not found), `>` (buffer full) or `?` (unknown command).

Differences from the ED of CP/M 2.2:

- ED keeps the case of the text. It does not change lowercase text to uppercase.
- ED has no commands J, M, N, O, R, U, V, X, Z and no line numbers.

## LOAD

```
LOAD NAME
```

Reads `NAME.HEX` and writes `NAME.COM`. The `.COM` file contains the memory from 0100H to the last byte of the HEX file. LOAD fills the gaps with zeros. A record of length 0 ends the HEX file.

At the end, LOAD shows the first and the last address and the number of bytes. It also shows the number of 128-byte records that it wrote.

| Message | Cause |
|---|---|
| `NO HEX FILE` | `NAME.HEX` does not exist |
| `ADDRESS BELOW 0100H` | A record is for an address below 0100H |
| `PROGRAM TOO LARGE` | The program goes past the end of the memory of LOAD |
| `CHECKSUM ERROR` | A record has a wrong checksum |
| `INVALID HEX DIGIT` | The file has a character that is not a hexadecimal digit |
| `NOTHING TO LOAD` | The file has no data |

## PIP

PIP copies files, and copies data to and from devices.

```
PIP destination=source
PIP destination=source1,source2,...
PIP
```

| Form | Action |
|---|---|
| `PIP d:=afn` | Copies the files that match to drive d:. PIP shows `COPYING -` and each name. |
| `PIP d:new.typ=old.typ` | Copies a file. `d:` alone as the destination keeps the name. |
| `PIP new=a,b,c` | Joins the files. Each file ends at its first Ctrl-Z. |
| `PIP LST:=file` | Prints a file. `CON:` and `PUN:` also work as destinations. |
| `PIP file=CON:` | Copies from the console to a file, until Ctrl-Z. `RDR:` (the reader) also works. |
| `PIP file=NUL:` / `EOF:` | `NUL:` gives 40 null bytes. `EOF:` gives one Ctrl-Z. |
| `PIP` | Shows the prompt `*` and runs each command. An empty line ends PIP. |

PIP writes the copy to `NAME.$$$`. At the end, it gives the destination name to that file. So you can copy a file onto itself. PIP reads options in brackets (`[V]`) and ignores them.

| Message | Cause |
|---|---|
| `NO FILE: name` | The source file does not exist |
| `INVALID FORMAT` | The command has an error |
| `NO DIRECTORY SPACE` | The directory of the destination disk is full |
| `DISK WRITE ERROR` | The destination disk is full |

## STAT

STAT shows the status of disks and files, and sets attributes.

| Form | Action |
|---|---|
| `STAT` | Shows the free space on each drive that CP/M used since the last warm boot |
| `STAT d:` | Shows the free space on d: |
| `STAT d:=R/O` | Makes d: read-only until the next warm boot |
| `STAT afn` | Shows the size of the files, sorted by name |
| `STAT afn $R/O` | Makes the files read-only. `$R/W` makes them writable. |
| `STAT afn $SYS` | Gives the files the system attribute. `DIR` does not show them. `$DIR` removes the attribute. |
| `STAT DSK:` / `STAT d:DSK:` | Shows the disk parameters of the drives, or of d: |
| `STAT USR:` / `STAT d:USR:` | Shows the current user area and the user areas that have files |
| `STAT DEV:` | Shows the device of each logical device (the I/O byte) |
| `STAT CON:=CRT:` | Sets a device in the I/O byte |
| `STAT VAL:` | Shows the forms of the command |

The file list has these columns:

| Column | Meaning |
|---|---|
| `Recs` | The size in records of 128 bytes |
| `Bytes` | The space on the disk, in KB |
| `Ext` | The number of directory entries (extents) of the file |
| `Acc` | `R/O` or `R/W` |

The BIOS of CP/M-5801 does not use the I/O byte. `STAT CON:=CRT:` changes the I/O byte, but the devices stay the same.

## SUBMIT

```
SUBMIT NAME p1 p2 ...
```

Runs the commands of `NAME.SUB`. In the file, `$1` to `$9` are the parameters p1 to p9. `$$` is one `$`. `^X` (a `^` and a letter) is the control character Ctrl-X.

SUBMIT writes the commands to `A:$$$.SUB` and does a warm boot. The CCP then reads its commands from that file. When the file is empty, the CCP erases it. To stop the batch job, push a key while the CCP reads a command.

| Message | Cause |
|---|---|
| `No 'SUB' File Present` | `NAME.SUB` does not exist |
| `Parameter Error` | The command has more than 9 parameters, or the file has `$` before a character that is not 1 to 9 or `$` |
| `Command Buffer Overflow` | A line is too long after the parameters are in it |
| `Submit File Too Large` | The file has too many lines |
| `Directory Full` | Drive A: has no free directory entry |
| `Disk Write Error` | Drive A: is full |

## TBASIC

```
TBASIC
TBASIC NAME
```

TBASIC is Palo Alto Tiny BASIC, the interpreter of Li-Chen Wang. It shows `OK` and the prompt `>`. A line with a number goes into the program. A line without a number is a direct command. With a name, TBASIC first loads `NAME.BAS`. `BYE` goes back to CP/M. The [TBASIC manual](../tbasic/README.md) teaches the language to beginners.

| Command | Action |
|---|---|
| `LIST`, `LIST n` | Shows the program |
| `RUN` | Runs the program |
| `NEW` | Deletes the program |
| `SAVE name`, `LOAD name` | Write and read `name.BAS`, a text file |
| `BYE` | Goes back to CP/M |

TBASIC has 11 statements, for example `PRINT`, `INPUT`, `IF`, `GOTO` and `FOR`. The functions are `ABS`, `RND` and `SIZE`. The numbers are integers from -32767 to 32767. The variables are `A` to `Z` and the array `@`.

The messages are `WHAT?` (TBASIC does not understand), `HOW?` (TBASIC cannot do it) and `SORRY` (no memory). Ctrl-C stops a program.

The [Tiny BASIC reference](tbasic.md) gives the full language. [Tutorial 5](../tutorials/05-tiny-basic.md) teaches it.
