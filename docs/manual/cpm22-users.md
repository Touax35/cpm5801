# CP/M-5801 for users of CP/M 2.2

This guide is for you if you know CP/M 2.2 on an 8080 or Z80 computer. It tells you what stays the same and what changes.

## What stays the same

- The commands DIR, ERA, TYPE, REN, SAVE and USER, and the change of the drive.
- The command line and its control keys.
- The file names, the wildcards and the user areas.
- The disk directory and the allocation of blocks, so cpmtools reads the disks.
- The 41 numbers of BDOS functions (0 to 40), the FCB of 36 bytes and the page zero.
- The 17 entries of the BIOS, in the same order.
- The messages of the CCP and the BDOS.

## Programs

A `.COM` file for the 8080 or the Z80 does not run. CP/M-5801 has no 8080 mode. To move a program, you must write it again in LH5801 code, or write it again in Tiny BASIC.

## Registers

| 8080 | LH5801 |
|---|---|
| A | A |
| B, C | UH, UL |
| D, E | YH, YL |
| H, L | XH, XL |
| SP | S |
| CALL 5 | `SJP 5` |
| RET | `RTN` |
| JMP 0 | `JMP 0` |

## Move a program from 8080 code

Translate the program instruction by instruction, and obey these differences:

| 8080 habit | On the LH5801 |
|---|---|
| `JC` after a compare jumps on a borrow | C is set when there is no borrow. Use `BCR`. |
| `ADI` adds without the carry | `ADI` uses the carry. Write `REC` first. |
| `SUI` subtracts without the carry | `SBI` uses the carry. Write `SEC` first. |
| `MVI` changes no flag | `LDI` changes no flag either |
| `MOV A,M` changes no flag | `LDA` sets Z |
| `LXI`, `DW` store low byte first | Code addresses have the high byte first. CP/M data stays low byte first. |
| Relative jumps do not exist | Branches reach 255 bytes. Use `JMP` for more. |
| `DCR C` then `JNZ` | `LOP` loops UL+1 times |

The [programming guide](../reference/programming.md) gives examples.

## The system

| Item | CP/M 2.2, 8-inch system | CP/M-5801 |
|---|---|---|
| CCP size | 2 KB | 2.25 KB |
| BDOS size | 3.5 KB | 4.5 KB |
| System tracks | 2 | 3 |
| BDOS start | CCP + 800H | CCP + 900H |
| Jumps at 0000H and 0005H | `C3`, low byte first | `BA`, high byte first |
| Vectors | Page zero (`RST`) | FF00H to FFFFH |
| I/O | I/O ports | Registers in the second memory space, ME1 |

A program must find the top of memory at 0006H. It must not compute the address of the BDOS from the address of the CCP.

## Utilities

| Utility | In CP/M-5801 |
|---|---|
| STAT | Present |
| PIP | Present. It reads the options in brackets and ignores them. |
| ED | Present, without J, M, N, O, R, U, V, X, Z and line numbers |
| ASM | LH5801 instructions, and no macros or conditional lines |
| LOAD | Present |
| DDT | LH5801 code, without A, T and U |
| DUMP, SUBMIT | Present |
| SYSGEN, MOVCPM | Replaced by the build on your computer |
| FORMAT, COPY | Not necessary: a disk is a file on your computer |

## Your old disks

A floppy image of 8080 CP/M has 2 system tracks, and CP/M-5801 expects 3. Copy the files out with cpmtools and the format `ibm-3740`, then copy them to a CP/M-5801 disk. The chapter [Work with disk images](host-tools.md#get-files-from-a-disk-of-another-cpm-system) gives the commands.
