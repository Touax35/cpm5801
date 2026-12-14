# Internals

This page explains how CP/M-5801 works inside. It is for readers who change the system, the utilities or the emulator. The [maintenance guide](maintenance.md) gives the procedures.

## Components

| Part | Source | Built to |
|---|---|---|
| CPU model | `sail-lh5801/` (submodule) | `build/model/cpu_sail.c` |
| Machine (emulator) | `host/cpm_machine.c`, `host/cpm_io.h` | `build/cpm5801` |
| Assembler for the build | `tools/aslh5801/` (submodule) | `tools/aslh5801/asxmak/linux/exe/aslh5801` and `aslink` |
| Boot ROM | `os/boot.asm` | `build/os/boot.hex` |
| CCP | `os/ccp.asm` | `build/os/ccp.hex` |
| BDOS | `os/bdos.asm` | `build/os/bdos.hex` |
| BIOS | `os/bios.asm` | `build/os/bios.hex` |
| Common definitions | `os/cpm.inc` (memory layout), `os/io.inc` (I/O registers) | |
| Utilities | `utils/*.asm`, `utils/*.inc` | `build/utils/*.com` |
| Disk formats for cpmtools | `os/diskdefs` | |
| Build tools | `tools/*.py`, `tools/runtest.sh` | |
| Tests | `test/` | `build/test/` |

## The port

CP/M 2.2 has three parts. The CCP reads the commands. The BDOS gives the system functions to programs. The BIOS is the interface to the hardware. Digital Research wrote the CCP and the BDOS in 8080 assembly language. Its rights holder released the sources for reuse in 2022.

The CCP and the BDOS of CP/M-5801 are translations of `CCP.ASM` and `OS3BDOS.ASM`, routine by routine. The labels and the comments of the original stay in the translation. So you can compare each routine with the 8080 source. DUMP is a translation of `DUMP.ASM` in the same way. TBASIC is a translation of Palo Alto Tiny BASIC 2.0 for the 8080 in the same way (see [TBASIC](#tbasic)). The BIOS, the boot ROM and the other utilities are new.

### Register mapping

The translation gives each 8080 register a fixed LH5801 register:

| 8080 | LH5801 |
|---|---|
| A | A |
| HL (H, L) | X (XH, XL) |
| DE (D, E) | Y (YH, YL) |
| BC (B, C) | U (UH, UL) |
| SP | S |

The BDOS and BIOS calls use the same mapping. For example, the function number goes in C on the 8080 and in UL on the LH5801.

### Translation rules

The LH5801 and the 8080 differ in some details. The translation follows these rules:

- After a subtraction or a compare, a set C on the LH5801 means no borrow. On the 8080, a set C means a borrow. So an 8080 `JC` becomes `BCR`, and `JNC` becomes `BCS`.
- `LDI` and `STA` change no flag. `LDA`, `POP A` and the 8-bit `INC` and `DEC` set Z. The 16-bit `INC` and `DEC` and the 16-bit `POP` change no flag. The translation adds a compare where the 8080 code tests a flag that the LH5801 does not set.
- `ADI A` and `SBI A` use the carry. The translation puts `REC` or `SEC` before them.
- Some 8080 idioms are macros at the start of `os/bdos.asm` and `os/ccp.asm`.

### Byte order

The LH5801 reads code addresses with the high byte first. The 8080 stores 16-bit values with the low byte first. CP/M-5801 uses both orders:

- Code addresses are high byte first: the jumps at 0000H and 0005H, the jump tables, the vectors.
- CP/M data is low byte first, as on the 8080: the FCB, the directory, the DPH (disk parameter header) and the DPB (disk parameter block).

So the disks are the same as the disks of 8080 CP/M, and cpmtools reads them.

### Memory layout

The file `os/cpm.inc` gives the layout:

| Part | Address | Size in LH5801 code | Size in 8080 code |
|---|---|---|---|
| CCP | D800H | 2.25 KB (to E089H) | 2 KB |
| BDOS | E100H | 4.5 KB (to F2CDH) | 3.5 KB |
| BIOS | F300H | about 1.3 KB, with its buffers | |
| Vectors | FF00H | 256 bytes | |

The LH5801 code is larger than the 8080 code. So the BDOS starts 900H after the CCP, not 800H. The system (D800H-FEFFH) needs 78 sectors. So the floppy disks have 3 system tracks, not 2.

## The BIOS

The BIOS starts with the 17 jumps of CP/M 2.2, in the same order.

The cold boot removes the boot ROM, sets all vectors at FF00H-FFFFH to an error routine, and clears the I/O byte and the current drive. The error routine shows `BIOS: unexpected interrupt or vector` and does a warm boot. The reset vector goes to the cold boot.

The warm boot reads 54 sectors from track 0 of A: to D800H. These sectors contain the CCP and the BDOS. Then the BIOS writes the jumps at 0000H and 0005H, sets the DMA address to 0080H, and jumps to the CCP. If the current drive does not exist, the BIOS selects A:. This happens after a `Bdos Err On X: Select`.

The console, the printer and the reader and punch use the I/O registers directly. The BIOS does not use the I/O byte.

The disk routines copy the drive, the track, the sector and the DMA address to the I/O registers. Then they write the command. The emulator does the transfer at once. So the BIOS has no wait and no interrupt.

Each drive has a DPH. The floppy disks share one DPB and one skew table. The skew table changes logical sectors to physical sectors with a skew of 6, as in the IBM 3740 format. The hard disk has its own DPB, no skew table and no check vector. CP/M needs no check vector for a disk that you cannot change.

## The CCP

The CCP is the CCP of CP/M 2.2, with these changes:

- No test of the serial number. The original compares the serial number of the CCP with the serial number of the BDOS.
- The stack has 32 bytes, not 16. Programs start on this stack, and LH5801 programs push more bytes.
- The CCP calls a program with `SJP 0100H`. The program returns with `RTN` or with a jump to 0000H.

## The emulator

### Build

The Makefile compiles the Sail sources of `sail-lh5801` to C with `sail -c`. It then compiles that C file, the C run-time of Sail, the memory interface of `sail-lh5801`, and `host/cpm_machine.c` to one program.

### Main loop

`main` reads the options, loads the ROM and the HEX files, attaches the disks, and resets the CPU. Then it executes one instruction at a time until a program writes to `EMU_EXIT`, or until an error.

### Memory and I/O

The CPU model calls the machine for each memory access. The access has a space (ME0 or ME1) and an address. ME0 is an array of 64 KB. While the ROM is on, a read from F800H-FFFFH comes from the ROM. ME1 has the I/O registers at F000H-F0FFH and RAM elsewhere.

### Disks

A drive is an image file. The size of the file selects the geometry. A sector is at the position `(track * sectors + sector - 1) * 128` in the file. The BIOS writes the command. Then the emulator reads or writes the sector.

### Console

On a terminal, the emulator uses raw mode, without echo and without signals, except Ctrl-\. With a pipe, the console status uses a counter. The status shows no key until a program reads it 1000 times without output. A key read sets the counter back to 0. So CP/M sees the next line of a script only during a wait for a key. Without this rule, the BDOS sees a key during the output of `DIR` or `TYPE`, and it stops the output.

### SYSGEN

`--sysgen X` writes the memory from D800H to FEFFH to the first 78 sectors of drive X, in physical order. The boot ROM reads them back in the same order.

## The utilities

All utilities start at 0100H. They use the BDOS only. They share two files:

- `utils/util.inc`: the BDOS function numbers and the macros `bdos`, `ld_x` and `ld_y`.
- `utils/lib.inc`: the routines `putc`, `crlf`, `blank`, `pstr`, `pstrz`, `phex`, `pdec` and `pdec24`.

The build makes a `.COM` file from the HEX file of `aslink` with `tools/hex2com.py`. That tool fills the gaps with zeros.

### DDT

`DDT.COM` contains a loader and the body of DDT. The loader runs at 0100H and copies the body to C000H. `hex2com.py` puts the data for addresses at or above 8000H directly after the data below 8000H. That data is the body. So the file stays small.

DDT changes the jump at 0005H to go to a jump in its body. The body jumps to the BDOS. So a program sees C000H as the top of its memory.

A breakpoint is the instruction `VEJ F6` (one byte). DDT puts the address of its breakpoint routine in the vector at FFF6H. The routine saves the registers, puts back the original bytes, and shows the prompt. `G` without a breakpoint returns to the program with `RTI`.

The disassembler uses tables in `utils/distab.inc`. `tools/mkdistab.py` makes these tables from the instruction list of ASLH5801, `tools/aslh5801/aslh5801/lh5801.csv`. Each opcode, without and with the prefix FDH, has a mnemonic number and a format. A format is a string. In the string, `@` is a 16-bit address, `$` is a byte, `>` and `<` are branches, and `%` is the opcode itself.

### ASM

ASM reads the source twice. The first pass gives the labels their values. The second pass writes the HEX file and the listing.

The symbol table starts after the code of ASM and grows up to the BDOS. Each entry has 16 bytes: 13 characters, a flag byte, and the value (low byte first). ASM searches the table from the start.

The instructions come from the table `as_tab` in `utils/distab.inc`. `mkdistab.py` makes it from the same instruction list. Each entry has a mnemonic number, a format, flags and the opcode. The flags tell whether the form has the prefix FDH and a value. For an instruction, ASM tries each form of the mnemonic on the operands, in the order of the table. The forms without a value come first. Then the forms with more fixed characters come first. So `(U),#n` comes before `(ab),#n`, and `#(ab)` before `#n`. Without this order, ASM reads `U` as a symbol.

A branch has a forward form and a backward form. ASM computes the distance and selects the form. In the first pass, an undefined target gets the backward form. Both forms have 2 bytes, so the addresses do not change.

The test `asm` makes `FORMS.ASM` with `tools/mkforms.py`. It contains every form of every instruction. The test assembles it with ASM on CP/M-5801 and with ASLH5801 on the host, and compares the bytes.

### LOAD

LOAD clears the memory from its end to the BDOS. It then puts each byte of the HEX file at its address minus 0100H, plus the start of that memory. At the end, it writes the memory from 0100H to the last byte as the `.COM` file.

### TBASIC

`utils/tbasic.asm` is a translation of `tinybasic-2.0.asm`. The source is in the z80pack repository. That file is Palo Alto Tiny BASIC of Li-Chen Wang, in the Intel mnemonics of Roger Rauskolb. It has the CHGSGN fix of Udo Munk. The translation keeps the routines, the labels and the comments of the 8080 source, in the same order. It uses the register mapping of the CCP and the BDOS: HL is X, DE is Y (the text pointer), BC is U, A is A.

#### The 8080 routines

The 8080 source calls its seven most frequent routines with `RST 1` to `RST 7`. In the translation, they are subroutines with names: `tstv` (RST 7), `comp` (RST 4), `ignblk` (RST 5), `outc` (RST 2) and `expr` (RST 3). `finish` (RST 6) is a jump target, because the 8080 code removes its return address at once.

`TSTC` (RST 1) is the macro `tstc ch, label`. The 8080 version reads the character and the distance of the jump from the two bytes after the `RST`. The macro skips the blanks and compares. If the character is different, the macro jumps to `label`. If the character is the same, it passes the character.

If `QTSTG` of the 8080 finds a string, it skips the 3 bytes after its call (a jump). If the translation finds a string, it returns with C set. The caller branches on C.

`CURRNT` points to the current line. The 8080 code points it into its own code to show two special cases: a direct command (the bytes `00 00` of an instruction) and `INPUT` (a negative byte). The translation points it to two constants: `zero` (`00 00`) and `negflg` (`00 80`).

#### Flags and arithmetic

`comp` sets C for X equal to or larger than Y, as the LH5801 does after a compare. The 8080 `RST 4` sets C for HL smaller than DE. So each `JC` after a compare becomes `BCR`, as in the BDOS. `FNDLN` keeps the 8080 meaning of C (set: past the end of the text), because its callers test it after other code. It sets C with `SEC` or `REC` just before it returns.

The LH5801 has no sign flag. The translation tests bit 7 with `BII A,#0x80`. An addition tests the overflow with the V flag (`BVR`, `BVS`). The 8080 code compares the signs of the operands and of the result.

#### The stack

`PSH X` writes XL, then XH, at decreasing addresses. So a word on the stack has its high byte first. S points to the free byte under the top word. The top word is at S+1 and S+2. Three parts of the code depend on this order:

- The macro `xthl` (the 8080 `XTHL`) pops the top word and pushes X back as two `PSH A`: the low byte first.
- `XP18` (the relation operators) swaps the two top words of the stack in the same way.
- `FOR` searches the stack for an active loop with the same variable. Each loop has 10 bytes, with `LOPVAR` at the top. The search starts at S+1 and compares the high byte first.

`GOSUB` and `INPUT` keep the value of S in `STKGOS` and `STKINP`. `RETURN` and `INPERR` put it back with `STX S`.

#### Tables

`EXEC` compares the text with the words of a table. Each word ends with the address of its routine, high byte first, with bit 7 set. The macro `dwa` writes `.dw addr+0x8000`, because `.dw` puts the high byte first. `EXEC` jumps to the address with `STX P`. Before the compare, `EXEC` changes a lowercase letter to uppercase. `TSTV` does the same for variables. So programs can use lowercase.

#### Memory

| Area | Address |
|---|---|
| Code of TBASIC | 0100H to `lstrom` |
| Data of TBASIC | after `lstrom` |
| Program text | `txtbgn` (the end of the data) to `txtunf` |
| Free memory, and the `@` array from its top down | `txtunf` to `varbgn` |
| Variables A to Z | `varbgn`+2 to `varbgn`+53 |
| Input buffer (80 characters) | `bufp` to `bufe` |
| Stack (512 bytes) | `stklmt` to `stktop` |
| BDOS | from the page at 0006H |

`INIT` computes `stktop`, `stklmt`, `bufe`, `bufp` and `varbgn` from the page of the BDOS at 0006H. Then it sets the 56 bytes from `varbgn` to 0, so the variables A to Z start at 0. So TBASIC uses the memory of the CCP too. `BYE` does a warm boot, which loads the CCP again.

The input buffer must be above the program text. For a direct command, the text pointer is in the buffer. `RUNNXL` stops at a text pointer past `txtunf`, so a direct command stops after its line.

`RND` takes 16-bit numbers from the code of TBASIC, from `start` to `lstrom`. Each call starts one byte further. The 8080 version reads its ROM in the same way.

#### Input and output

`OUTC` prints with BDOS function 6. It does not use function 2, because function 2 reads the keyboard to find Ctrl-S. That read takes the keys from `CHKIO`. `CHKIO` reads with function 6 (FFH) and does not wait. `RUNSML` calls it before each statement, to find Ctrl-C and Ctrl-O.

`GETLN` (a line of input) waits for each key with the BIOS entry CONIN. CP/M 2.2 has no BDOS function that waits for a key without an echo. A loop on function 6 works too, but with a script the emulator gives a key only after 1000 reads. That takes more than 100 000 instructions for each key. `getch` finds CONIN at the address of the warm boot jump (0001H) plus 6.

#### SAVE and LOAD

`SAVE` sets `outdev` to 1. Then `PUTCH` sends the characters to `fputc`, which fills the record buffer at 0080H and writes each full record. `SAVE` uses `PRTLN`, the routine of `LIST`. So the file is the same as the output of `LIST`.

`LOAD` sets `loading` to 1 and reads the file into the input buffer, one line at a time. Each line goes to `ST3A`, the part of the main loop after `GETLN`. At the end of a line, `ST3A` goes back to `ldnext` while `loading` is 1. `RSTART` and `ERROR` set `loading` and `outdev` to 0.

## Tests

`make test` runs each test in `test/` with `tools/runtest.sh`. The [test README](../test/README.md) gives the kinds of tests and the list.
