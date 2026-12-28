# Introduction

## The CP/M-5801 system

CP/M is an operating system for small computers. It reads your commands, runs programs, and keeps files on disks. Digital Research wrote CP/M 2.2 for the Intel 8080 CPU, and it also runs on the Zilog Z80.

The Sharp LH5801 is the CPU of the Sharp PC-1500 pocket computer. It does not run 8080 code. CP/M-5801 is CP/M 2.2 translated to the LH5801, together with a machine that has 64 KB of memory, a console and four disk drives. That machine is an emulator, a program on your computer. A board design for a real machine also exists, but the board is not built.

The system has these parts:

| Part | Contents |
|---|---|
| The emulator | The CPU model of `sail5801`, the memory, the console and the disk drives |
| The boot ROM | Loads the system from drive A: at reset |
| CCP | Reads the commands |
| BDOS | Gives the system functions to programs |
| BIOS | Controls the hardware |
| Utilities | STAT, PIP, ED, ASM, LOAD, DDT, DUMP, SUBMIT, TBASIC and the game CRACK |

## Differences from CP/M on a Z80

The commands, the file names, the BDOS functions and the disk directory are those of CP/M 2.2. These items differ from a CP/M system for the Z80, such as CP/M on the Apple II with the SoftCard:

- Programs contain LH5801 code. A `.COM` file for the 8080 or the Z80 does not run.
- The assembler ASM and the debugger DDT use the LH5801 instructions.
- The system uses 3 tracks of the system disk. The usual 8-inch CP/M disk uses 2.
- The language is Tiny BASIC, not Microsoft BASIC. It has whole numbers only.
- A program that calls the BDOS or the BIOS uses LH5801 registers in place of the 8080 registers.
- There are no SYSGEN, MOVCPM or FORMAT programs in CP/M. Your computer does this work (see [Work with disk images](host-tools.md)).
- There is one CPU. A program cannot call code of a second CPU.

## System requirements

You need a computer with Linux or macOS. You need GNU make, a C compiler, Python 3, GMP, and the Sail compiler with z3. cpmtools is necessary to put the utilities on the system disk. [Installation](../install.md) gives the details.

## Terms

| Term | Meaning |
|---|---|
| Host | Your computer, which runs the emulator |
| Machine | The computer that CP/M-5801 sees: the emulator or the board |
| Disk image | A file on the host that holds the contents of one disk |
| System disk | A disk image with CP/M on its system tracks |
| Console | The terminal in which you type commands |

The [glossary](../glossary.md) defines the other terms.

## How to use this manual

| Part | Read it to |
|---|---|
| 1. Installation and operation | Build the system, start it, and learn the commands |
| 2. Software and hardware details | Write programs, and know the memory and the devices |
| 3. CP/M reference | Find the details of a command, a utility or the assembler |
| 4. Tiny BASIC | Learn to program in BASIC, and find the details of the language |
| 5. Software utilities | Manage disk images from the host |

If CP/M is new to you, read part 1 in order. If you know CP/M, read the list of differences above, then [Software details](software-details.md).
