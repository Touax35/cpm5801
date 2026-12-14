# Glossary

This page defines the terms of CP/M and of the LH5801 that the documentation uses.

| Term | Meaning |
|---|---|
| afn | An ambiguous file name: a file name with the wildcards `?` or `*` |
| ASLH5801 | The LH5801 version of the ASxxxx assembler. The build uses it on your computer. |
| BDOS | Basic disk operating system. The part of CP/M that gives the system functions to programs. |
| BIOS | Basic input/output system. The part of CP/M that controls the hardware. |
| Block | The unit of disk space: 1 KB on a floppy disk, 4 KB on the hard disk |
| Breakpoint | An address where DDT stops a program |
| CCP | Console command processor. The part of CP/M that reads the commands. |
| Cold boot | The start of CP/M after a reset. The boot ROM loads the system from drive A:. |
| `.COM` file | A program file. CP/M loads it at 0100H. |
| DMA address | The address of the 128-byte buffer for the next disk transfer |
| DPB | Disk parameter block. The size and the layout of a disk. |
| DPH | Disk parameter header. The tables of the BIOS for one drive. |
| Extent | A directory entry of a file. It covers 16 KB on a floppy disk and 32 KB on the hard disk. |
| FCB | File control block. A 36-byte block in memory that identifies a file for the BDOS. |
| HEX file | A program in Intel HEX format: lines of hexadecimal text with addresses and checksums |
| I/O byte | A byte at 0003H that selects the physical device of each logical device. The BIOS of CP/M-5801 ignores it. |
| Interpreter | A program that runs the text of a program directly, without an assembly. TBASIC is an interpreter for Tiny BASIC. |
| LH5801 | The 8-bit CPU of the Sharp PC-1500 pocket computer |
| ME0, ME1 | The two 64 KB memory spaces of the LH5801. CP/M uses ME0. The I/O registers are in ME1. |
| Page zero | The memory from 0000H to 00FFH. It contains the data of CP/M for a program. |
| Record | 128 bytes. The unit of file transfer in CP/M. |
| Sail | A language for the definition of instruction sets. The CPU model of the emulator is written in Sail. |
| Skew | The order of the logical sectors on a track. It gives the BIOS time between two sectors on a real disk. |
| System tracks | The first tracks of drive A:. They contain the CCP, the BDOS and the BIOS. |
| TPA | Transient program area. The memory for programs, from 0100H to D7FFH. |
| ufn | An unambiguous file name, without wildcards |
| User area | One of 16 separate groups of files on a disk, 0 to 15 |
| VEJ | A one-byte LH5801 call through a vector at FFC0H-FFF6H. DDT uses VEJ F6 for breakpoints. |
| Warm boot | A new start of the CCP and the BDOS from drive A:, without a new BIOS. Ctrl-C at the prompt starts it. |
