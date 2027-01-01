# The hardware board

The directory `machine/` holds the design of a real CP/M-5801 machine. The design is version 0.2. The VHDL description boots in a simulation, and the schematic passes the electrical rules check of KiCad. The board is not built, and it has no PCB layout. The BIOS for the board is not written, so the system of this manual runs on the emulator only.

## Blocks

| Block | Part | Function |
|---|---|---|
| CPU | Sharp LH5801, with a 2.4576 MHz crystal | Runs CP/M |
| I/O | Sharp LH5810 or LH5811 | Ports, serial output, interrupt |
| RAM | 128 KB static RAM | 64 KB for ME0 and 64 KB for ME1 |
| Boot ROM | AT28C64B, 2 KB in use | Starts the system |
| Decoder | 74HC logic | Selects the LH5810, the ROM and `ROM_OFF` |
| Console | Serial cable at 9600 Bd | The terminal |
| Disks | microSD card in SPI mode | Drives A: to D: |
| Power | 3 AA cells | 4.73 V for the chips, 3.3 V for the card |

## Differences from the emulator

The memory of the board is the memory that CP/M sees in the emulator: 64 KB of RAM in ME0, with the boot ROM over F800H-FFFFH until a write to F01FH in ME1. The devices are different:

| Function | Emulator | Board |
|---|---|---|
| Console input | A register | A serial line that the software reads bit by bit, with an interrupt |
| Console output | A register | The serial output of the LH5810 |
| Disks | Registers that move a full sector | SPI to the card, in blocks of 512 bytes |
| Printer | A file | A parallel port |
| Punch and reader | Files | A second serial line |

So the board needs its own boot ROM and BIOS. The CCP and the BDOS stay the same, because they use the hardware only through the BIOS.

## Clock and bus

The crystal has 2.4576 MHz. The LH5801 divides it by 2, so the system clock is 1.2288 MHz. A machine cycle is 2 periods of the system clock. The LH5810 divides the system clock by 128, which gives the console rate of 9600 Bd. Measure the system clock on the first board, because this value comes from the design of the PC-1500.

The address and the R/W line are stable before ME0 or ME1 rises. A 55 ns RAM and a 150 ns ROM need no wait states at this clock.

## Address decoding

The CPU output ME1 is the address line A16 of the RAM. So ME0 uses the first 64 KB of the chip, and ME1 uses the second 64 KB. The decoder selects page F0H of ME1: F000H-F00FH is the LH5810, and F010H-F01FH is `ROM_OFF`. At reset, a flip-flop enables the boot ROM for reads at F800H-FFFFH. The first write to `ROM_OFF` clears it.

## Interrupts on the board

| Vector | Source |
|---|---|
| FFF8H | MI: the LH5810. The start bit of the console input raises it. |
| FFFAH | The timer in the LH5801 |
| FFFCH | NMI, not used |

## Parts list

| Reference | Part |
|---|---|
| U1 | Sharp LH5801 |
| U2 | Sharp LH5810 or LH5811 |
| U3 | AS6C1008-55, 128 KB static RAM |
| U4 | AT28C64B, boot ROM |
| U5 to U11 | 74HC688, 74HC138, 74HC30, 74HC10, 74HC32, 74HC74, 74HCT14 |
| U12, U13 | 74LVC125, 74AHCT1G125 |
| U14, U15 | MCP1700-3302E (3.3 V), TPS63000 (4.73 V) |
| Q1 | DMG2305UX, protection against reversed cells |
| Y1, L1 | 2.4576 MHz crystal, 2.2 µH coil |
| J1 to J5 | Headers: CPU inputs, console, punch and reader, printer, extension |
| J6 | microSD socket with card detect |
| BT1, SW1, SW2 | Holder for 3 AA cells, power switch, reset button |

The values of the resistors and capacitors are in the schematic. The LH5801 and the LH5810 are no longer made. `machine/doc/pcb.md` gives the jumpers, the layout rules and the checks before an order.

## Schematic

The KiCad project is in `machine/kicad/`. The text of the schematic is in French.

<!-- schematic -->

## Disks on the card

The card has no file system for CP/M. Each disk is a fixed area of the card. The first block of A: is 0, of B: is 1024, of D: is 2048 and of C: is 4096. A block has 512 bytes. A disk image of the emulator goes to its area without a change.

The CP/M computer on the Tang Nano 20K (repository `nano1500`) is different: its disks are the files `a.img` to `d.img` on a FAT32 card.

## Open points

Some pins of the LH5801 are not certain, because the sources disagree. The file `machine/doc/cpu-interface.md` has the table. Examine these points on the real chip before you order a board.

## More information

The directory `machine/doc/` describes the memory map, the CPU signals, the I/O, the RTL and the PCB. Start with `machine/README.md`.
