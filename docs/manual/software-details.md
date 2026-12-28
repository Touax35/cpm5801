# Software details

This chapter gives the conventions of CP/M-5801 that a programmer must know. The [programming guide](../reference/programming.md) tells you how to write a program.

## The two memory spaces

The LH5801 has two memory spaces of 64 KB each, ME0 and ME1. CP/M and its programs are in ME0. The I/O registers are in ME1, from F000H to F0FFH. An instruction reads or writes ME1 only if it has the `#` form, for example `LDA #(CON_STAT)`. So a program cannot reach a device by accident with a wrong address in ME0.

On a Z80 card for the Apple II, the Z80 and the 6502 see the same memory at different addresses, and the software translates one address into the other. CP/M-5801 has one CPU, so it has no address translation.

## Memory use

| Addresses | Contents | Loaded |
|---|---|---|
| 0000H-00FFH | Page zero | By the BIOS at each boot |
| 0100H-D7FFH | TPA, the memory for programs (55 KB) | By the CCP, one program at a time |
| D800H-E0FFH | CCP | At the cold boot and at each warm boot |
| E100H-F2FFH | BDOS | At the cold boot and at each warm boot |
| F300H-FEFFH | BIOS and its buffers | At the cold boot |
| FF00H-FFFFH | Vectors of the LH5801 | By the BIOS at the cold boot |

At reset, the boot ROM covers F800H-FFFFH for reads. The BIOS removes it during the cold boot. After that, all 64 KB of ME0 are RAM.

## Byte order

The LH5801 reads a code address with the high byte first. CP/M data, such as the FCB and the directory, has the low byte first, as on the 8080. A program must use the correct order for each kind of value:

| Value | First byte |
|---|---|
| The address in a jump or a call | High |
| A vector | High |
| A 16-bit I/O register | High |
| A value in an FCB, a DPB or a directory entry | Low |

## Registers

A BDOS or BIOS call uses these registers in place of the 8080 registers:

| 8080 and Z80 | LH5801 |
|---|---|
| A | A |
| BC (B, C) | U (UH, UL) |
| DE (D, E) | Y (YH, YL) |
| HL (H, L) | X (XH, XL) |
| SP | S |

The BDOS function number goes in UL. The argument goes in Y or YL. Call the BDOS with `SJP 5`.

## Keyboard characters

The BIOS passes the console input to CP/M as 7-bit codes. CP/M-5801 has no table that changes the codes of the keys. If your terminal must send other codes, change the configuration of the terminal on the host.

The emulator takes one key for itself: Ctrl-\ stops it. All other keys, Ctrl-C included, go to CP/M.

## Screen control

CP/M-5801 sends each output character to your terminal without a change. It has no table of screen functions, so a program must send the sequences that your terminal knows. Most terminals of Linux and macOS know the ANSI sequences. In this table, ESC is the character 1BH:

| Function | Sequence |
|---|---|
| Clear the screen | ESC `[2J` |
| Clear to the end of the screen | ESC `[J` |
| Clear to the end of the line | ESC `[K` |
| Move the cursor to the top left | ESC `[H` |
| Move the cursor to row r, column c (decimal numbers from 1) | ESC `[r;cH` |
| Cursor up, down, right, left | ESC `[A`, ESC `[B`, ESC `[C`, ESC `[D` |
| Inverse text, normal text | ESC `[7m`, ESC `[0m` |

The program [CLS.ASM](examples/cls.asm) clears the screen:

<!-- include: examples/cls.asm -->

## Logical and physical devices

CP/M has a byte at 0003H, the I/O byte, that can connect a logical device to another physical device. `STAT DEV:` shows it, and a BDOS call can read and set it. The BIOS of CP/M-5801 does not use it. So a change of the I/O byte has no effect, and each logical device has one physical device:

| Logical device | Physical device |
|---|---|
| `CON:` | Your terminal |
| `LST:` | The file `printer.txt` |
| `PUN:` | The file `punch.txt` |
| `RDR:` | The file `reader.txt` |

## Replace a device driver

All console, printer, punch and reader transfers of the BDOS go through the jump table of the BIOS. Each entry is a `JMP` instruction of 3 bytes: the code BAH, then the address, high byte first. A program can put the address of its own driver into an entry.

| Entry | Address of the jump | Address field |
|---|---|---|
| CONST | F306H | F307H-F308H |
| CONIN | F309H | F30AH-F30BH |
| CONOUT | F30CH | F30DH-F30EH |
| LIST | F30FH | F310H-F311H |
| PUNCH | F312H | F313H-F314H |
| READER | F315H | F316H-F317H |

Obey these rules:

- Put the driver above the BIOS. The BIOS and its buffers end below F804H, and the vectors start at FF00H. A warm boot does not load this area again, so the driver and the patch stay until the next cold boot.
- Keep the registers and the results as the [programming guide](../reference/programming.md#call-the-bios) gives them.
- The messages of the BIOS itself call its routines directly, so a patch does not change them.

The program [CAPS.ASM](examples/caps.asm) is an example. It puts a driver in front of CONOUT that shows lowercase letters in uppercase:

<!-- include: examples/caps.asm -->

Run it on CP/M-5801 with `ASM CAPS`, `LOAD CAPS` and `CAPS`.

To change a driver permanently, change `os/bios.asm` on the host. Then run `make os` and `make sysgen`.

## Interrupts and vectors

The devices of the emulator raise no interrupt. The vectors of the LH5801 are in RAM, from FF00H to FFFFH, and each one is an address with the high byte first:

| Address | Vector |
|---|---|
| FF00H-FFF6H | The table of the vector calls `VMJ` and `VEJ` |
| FFF8H | Maskable interrupt (MI) |
| FFFAH | Timer interrupt |
| FFFCH | Non-maskable interrupt (NMI) |
| FFFEH | Reset |

At the cold boot, the BIOS points all vectors to an error routine, and the reset vector to the cold boot. The error routine shows `BIOS: unexpected interrupt or vector` and does a warm boot. To handle an interrupt:

1. Write the address of your routine into the vector.
2. In the routine, save each register that you change, and put it back at the end.
3. End the routine with `RTI`.
4. Before the program ends, disable the interrupt again.

`SIE` enables the maskable interrupt, and `RIE` disables it. DDT uses the vector at FFF6H for its breakpoints.

## Find the drives

The system has four drives, A: to D:. A program that calls the BIOS entry SELDSK gets the address of the disk tables in X, or 0 if the drive does not exist. SELDSK does not tell whether the emulator has an image for the drive. A read of a drive without an image gives an error.

## Stop the emulator from a program

A write to `EMU_EXIT`, F0FFH in ME1, stops the emulator. The value is the exit code. The program [BYE.ASM](examples/bye.asm) does this, for example at the end of a SUBMIT file:

<!-- include: examples/bye.asm -->
