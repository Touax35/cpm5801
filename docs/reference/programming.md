# Programming guide

This guide tells you how to write a program for CP/M-5801. A program is LH5801 code in a `.COM` file. It uses the BDOS (basic disk operating system) for the console, the printer and the files. The program interface is the interface of CP/M 2.2, with the 8080 registers changed to LH5801 registers.

You can assemble a program in two ways:

- On CP/M-5801, with [ASM](asm-language.md) and LOAD.
- On your computer, with ASLH5801 and `tools/hex2com.py`. The [maintenance guide](../maintenance.md#add-a-utility) tells you how.

The [example programs](../examples/README.md) show the interface in complete programs.

## Memory map

| Addresses | Contents |
|---|---|
| 0000H-00FFH | Page zero: the data of CP/M for the program |
| 0100H-D7FFH | TPA (transient program area): the program and its data |
| D800H-E0FFH | CCP (console command processor). A program can use this memory. A warm boot loads the CCP again. |
| E100H-F2FFH | BDOS |
| F300H-FEFFH | BIOS (basic input/output system) and its buffers |
| FF00H-FFFFH | The vectors of the LH5801: the VEJ and VMJ table, the interrupts, and the reset |

The top of the memory for a program is the address in 0006H-0007H, minus 1. Do not use a fixed address for the top. A future system can have a different size.

The I/O registers of the machine are in the second memory space of the LH5801, ME1. A program does not need them. See the [machine reference](machine.md).

## Page zero

| Address | Size | Contents |
|---|---|---|
| 0000H | 3 | `JMP` to the warm boot entry of the BIOS (BIOS+3) |
| 0003H | 1 | I/O byte |
| 0004H | 1 | Current drive (low 4 bits, 0 = A:) and current user area (high 4 bits) |
| 0005H | 3 | `JMP` to the BDOS. Call the BDOS with `SJP 5`. |
| 005CH | 36 | Default FCB (file control block), with the first file name of the command tail |
| 006CH | 16 | The second file name of the command tail |
| 0080H | 128 | The command tail: a length byte, then the text. Also the default buffer for disk records (DMA buffer). |
| 0100H | | The start of the program |

The `JMP` instructions at 0000H and 0005H are LH5801 code: `BA` and an address, high byte first.

## Start of a program

The CCP loads `NAME.COM` at 0100H and calls it with `SJP 0100H`. At the start:

- The FCB at 005CH contains the drive and the name of the first word of the command tail. The FCB at 006CH contains the second word. A word without a name gives blanks.
- 0080H contains the length of the command tail, then the tail in uppercase. The tail starts with the space after the command name.
- The stack is in the CCP. It has room for 32 bytes. If the program needs more, it must set its own stack: `LDI S,#stack-1`.
- The DMA address is 0080H.

To end, the program executes `RTN` (if it kept the stack of the CCP) or `JMP 0` (a warm boot, always correct).

## Call the BDOS

Give the function number in UL and the argument in Y. Then call address 0005H:

```
        LDI     UL,#9           ; function 9: print a string
        LDI     YH,#>msg        ; Y = the address of the string
        LDI     YL,#<msg
        SJP     5
```

The registers of CP/M 2.2 on the 8080 map to the LH5801 registers:

| 8080 | LH5801 | Use in a BDOS call |
|---|---|---|
| C | UL | The function number |
| DE | Y | A 16-bit argument: an address, or a value |
| E | YL | An 8-bit argument: a character, a drive, a code |
| A | A | The 8-bit result |
| HL | X | The 16-bit result. XL is equal to A. |
| BC | U | Not used for arguments |

The BDOS does not keep any register. After the call, A, X, Y, U and the flags have unknown values, except for the results. Push the registers that you need to keep (`PSH X`) before the call, and pop them (`POP X`) after the call.

## BDOS functions

All 2.2 functions are available.

| No. | Function | Argument (Y or YL) | Result (A or X) |
|---|---|---|---|
| 0 | System reset (warm boot) | | Does not return |
| 1 | Console input: waits for a key and echoes it | | A = character |
| 2 | Console output | YL = character | |
| 3 | Reader input | | A = character |
| 4 | Punch output | YL = character | |
| 5 | List (printer) output | YL = character | |
| 6 | Direct console I/O, without echo and control keys | YL = FFH (input), FEH (status), or a character (output) | A = character (0: no key) |
| 7 | Get the I/O byte | | A = I/O byte |
| 8 | Set the I/O byte | YL = I/O byte | |
| 9 | Print a string that ends with `$` | Y = address | |
| 10 | Read a console line with editing | Y = buffer: size, count, text | The count and the text in the buffer |
| 11 | Console status | | A = FFH (a key is ready) or 0 |
| 12 | Version number | | X = 0022H (CP/M 2.2) |
| 13 | Reset the disk system, select A:, DMA = 0080H | | |
| 14 | Select a drive | YL = drive (0 = A:) | |
| 15 | Open a file | Y = FCB | A = directory code 0-3, or FFH (not found) |
| 16 | Close a file | Y = FCB | A = 0-3, or FFH |
| 17 | Search for the first file that matches | Y = FCB (can contain `?`) | A = 0-3 (the entry is in the DMA buffer at 32 x A), or FFH |
| 18 | Search for the next file | | As function 17 |
| 19 | Delete files | Y = FCB (can contain `?`) | A = 0-3, or FFH |
| 20 | Read the next record into the DMA buffer | Y = FCB | A = 0, or not 0 at the end of the file |
| 21 | Write the next record from the DMA buffer | Y = FCB | A = 0, or not 0 (the disk is full) |
| 22 | Make a file | Y = FCB | A = 0-3, or FFH (the directory is full) |
| 23 | Rename a file | Y = FCB: old name at 0, new name at 16 | A = 0-3, or FFH |
| 24 | Login vector: the drives in use | | X = one bit for each drive (bit 0 = A:) |
| 25 | Current drive | | A = drive (0 = A:) |
| 26 | Set the DMA address | Y = address of a 128-byte buffer | |
| 27 | Address of the allocation vector | | X = address |
| 28 | Make the current drive read-only | | |
| 29 | Read-only vector | | X = one bit for each drive |
| 30 | Set the file attributes | Y = FCB, with the attribute bits | A = 0-3, or FFH |
| 31 | Address of the DPB (disk parameter block) | | X = address |
| 32 | Get or set the user area | YL = FFH (get) or 0-15 (set) | A = user area |
| 33 | Read a random record | Y = FCB, with r0-r2 | A = 0, or an error code |
| 34 | Write a random record | Y = FCB, with r0-r2 | A = 0, or an error code |
| 35 | File size: the number of records | Y = FCB | r0-r2 in the FCB |
| 36 | Set the random record from the sequential position | Y = FCB | r0-r2 in the FCB |
| 37 | Reset some drives | Y = one bit for each drive | A = 0 |
| 40 | Write a random record, with a new block filled with zeros | Y = FCB, with r0-r2 | A = 0, or an error code |

Functions 38 and 39 do nothing, as in CP/M 2.2.

## The FCB

An FCB (file control block) is 36 bytes. It tells the BDOS which file to use. The CCP prepares one at 005CH. The multi-byte values in an FCB are low byte first, as on the 8080.

| Offset | Name | Contents |
|---|---|---|
| 0 | dr | Drive: 0 = the current drive, 1 = A:, 2 = B:, and so on |
| 1-8 | f1-f8 | The name, in uppercase, filled with blanks |
| 9-11 | t1-t3 | The type, filled with blanks. Bit 7 of t1 is the read-only attribute. Bit 7 of t2 is the system attribute. |
| 12 | ex | The current extent. Set it to 0 before you open the file. |
| 13-14 | s1, s2 | For the BDOS. Set s2 to 0 before you open the file. |
| 15 | rc | The record count of the current extent |
| 16-31 | d0-d15 | The blocks of the extent. For the BDOS. |
| 32 | cr | The current record for sequential access. Set it to 0 after the open. |
| 33-35 | r0-r2 | The random record number, low byte first |

## Read a file

1. Put the name in an FCB, or use the FCB of the CCP at 005CH.
2. Set ex, s2 and cr to 0.
3. Call function 15 (open). If A is FFH, the file does not exist.
4. Call function 20 (read) for each record. The record goes into the DMA buffer, at 0080H by default.
5. If function 20 gives A different from 0, the file has no more records. Stop.

A text file ends at the first Ctrl-Z (1AH). [WC.ASM](../examples/wc.asm) is a complete example.

## Write a file

1. Call function 19 (delete) to remove an old file with the same name.
2. Call function 22 (make). If A is FFH, the directory is full.
3. Put each record in the DMA buffer and call function 21 (write). If A is not 0, the disk is full.
4. Call function 16 (close). If you do not close the file, the directory does not show its last records.

## Call the BIOS

Most programs use the BDOS only. A program can also call the BIOS directly. The BIOS starts with 17 jumps, in the order of CP/M 2.2. The warm boot jump is at BIOS+3. The address of BIOS+3 is in 0001H-0002H, high byte first.

| Offset | Entry | Arguments | Result |
|---|---|---|---|
| 00H | BOOT: cold boot | | |
| 03H | WBOOT: warm boot | | |
| 06H | CONST: console status | | A = FFH (a key is ready) or 0 |
| 09H | CONIN: console input | | A = character |
| 0CH | CONOUT: console output | UL = character | |
| 0FH | LIST: printer output | UL = character | |
| 12H | PUNCH: punch output | UL = character | |
| 15H | READER: reader input | | A = character |
| 18H | HOME: track 0 | | |
| 1BH | SELDSK: select a drive | UL = drive | X = address of the DPH, or 0 |
| 1EH | SETTRK: set the track | U = track | |
| 21H | SETSEC: set the sector | U = sector | |
| 24H | SETDMA: set the DMA address | U = address | |
| 27H | READ: read a sector | | A = 0, or 1 for an error |
| 2AH | WRITE: write a sector | UL = write type | A = 0, or 1 for an error |
| 2DH | LISTST: printer status | | A = FFH (ready) |
| 30H | SECTRAN: translate a sector number | U = logical sector, Y = table | X = physical sector |

The BIOS entries do not keep the registers A, X, Y, U and the flags. Call an entry with `SJP`.

## LH5801 notes

The LH5801 has some rules that differ from the 8080. They cause most errors in new programs.

| Rule | Example |
|---|---|
| After a subtraction or a compare, a set C means no borrow. | After `CPI A,#10`, C is set for A from 10 to FFH. An 8080 `JC` becomes `BCR`. |
| `ADI` and `SBI` (and `ADC`, `SBC`) use the carry. | Write `REC` before `ADI A,#1`, and `SEC` before `SBI A,#1`. |
| `LDI`, `STA` and the 16-bit `INC` and `DEC` change no flag. | `LDI A,#0` does not set Z. Use `CPI A,#0` to test A. |
| `LDA`, `POP A` and the 8-bit `INC` and `DEC` set Z. | `LDA (count)` followed by `BZS` tests the byte. |
| Code addresses are high byte first. | `JMP 1234H` is `BA 12 34`. `DW 1234H` gives `12 34`. |
| CP/M data is low byte first. | The FCB, the DPB and the results in memory. Store a 16-bit counter low byte first. |
| `LOP` loops UL+1 times. | `LDI UL,#7` then a loop with `LOP` runs 8 times. |
| A relative branch reaches 255 bytes forward or back. | For a longer jump, use `JMP`. |

## A program skeleton

```
BDOS    EQU     0005H
        ORG     100H
start:  LDI     S,#stack-1      ; a stack of its own
        ; ... the program ...
        JMP     0               ; warm boot

        DS      64              ; the stack
stack:
        END
```
