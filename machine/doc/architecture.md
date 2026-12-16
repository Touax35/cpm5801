# Architecture

## Blocks

```
   3 x AA --- SW1 --- Q1 --- TPS63000 --- VCC 4.73 V --- MCP1700 --- 3.3 V (microSD)
                                                |
   crystal 2.4576 MHz --- LH5801 (pOS 1.2288 MHz)
                           |  AD0-AD15, D0-D7, ME0, ME1, R/W
                           |  MI  <--- INT        WAIT <--- WAIT
                           |                          |
                           +--- pOS ---> LH5810 <-----+---- bus
                           |               |
                           |   PA: printer    PB: RX console, RX aux, SD MISO, SD detect, BUSY
                           |   PC: SD SCK/MOSI//CS, /STROBE, TX aux, LED, /RTS
                           |   SD0: TX console (serial output)
                           |
                           +--- SRAM 128 KB  (A16 = ME1)
                           +--- boot ROM 2 KB (F800H-FFFFH, ME0, reads only)
                           +--- decoder: 74HC688, 74HC138, 74HC30, 74HC10, 74HC32, 74HC74
```

| Block | Part | Role |
|---|---|---|
| CPU | Sharp LH5801 | Runs CP/M. Two 64 KB spaces: ME0 and ME1. |
| I/O | Sharp LH5810 (or LH5811) | Two 8-bit ports, one 8-bit output port, a serial transmitter and receiver, two interrupt inputs, wait control |
| RAM | AS6C1008-55 (128 KB) | ME0 is the 64 KB of CP/M. ME1 is spare. |
| Boot ROM | AT28C64B (2 KB used) | Starts the system. Covers F800H-FFFFH for reads until `ROM_OFF`. |
| Decoder | 74HC logic | Page F0H of ME1, ROM select, `ROM_OFF` flip-flop |
| Console | Serial cable, 9600 Bd | TX is the LH5810 serial output. RX is a port bit with an interrupt. |
| Disks | microSD in SPI mode | A:, B:, C:, D: are fixed areas of the card |
| Power | 3 AA cells, buck-boost converter | 4.73 V for the chips, 3.3 V for the card |

## What is the same as the emulator

The part of the machine that CP/M sees as memory is the same:

- ME0 is 64 KB of RAM. A 2 KB boot ROM covers F800H-FFFFH for reads at reset. A write to `ROM_OFF` (F01FH, in ME1) removes it.
- The disk layouts are the same: the same images work in the emulator and on the card (see [io.md](io.md)).

## What is different

The emulator has an ideal console and an ideal disk controller. They are registers in ME1 (`CON_STAT`, `CON_DATA`, `DSK_CMD`, ...). This board has no such registers. It has the LH5810, and the software drives the serial output, the ports and the SPI lines of the card by itself.

| Function | Emulator | This machine |
|---|---|---|
| Console in | `CON_DATA` read, ready flag in `CON_STAT` | Software UART on PB7, started by an interrupt on the start bit |
| Console out | `CON_DATA` write | LH5810 serial output SD0, 9600 Bd, 8 data bits, 2 stop bits |
| Disk | `DSK_*` registers, a whole 128-byte sector in one command | SPI to the card, bit by bit through port C and port B. A block is 512 bytes. |
| Printer, punch, reader | Files | Port A, port C, port B |
| Interrupts | None | MI from the LH5810 (PB7 start bit) |
| `ROM_OFF` | F01FH | F01FH (the same) |
| `EMU_EXIT` | F0FFH | None. The machine has no exit. |

So the boot ROM and the BIOS must be rewritten for this machine. The CCP and the BDOS do not change, because they only call the BIOS. See [software.md](software.md).

## Two ways to use these documents

- **RTL model.** [rtl.md](rtl.md) tells how to put the existing LH5801 and LH5810 models of the `pc1500` repository on the board of this document. The same netlist is in the KiCad schematic, so the model and the board agree.
- **Board.** [pcb.md](pcb.md) gives what you must do to go from the schematic to a PCB.
