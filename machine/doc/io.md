# Input and output

## LH5810

The LH5810 is at F000H-F00FH of ME1. Only F004H-F00FH are registers.

| Address | Name | Use on this board |
|---|---|---|
| F004H | Reset of the divider | Write once at start |
| F005H | U (receive data) | Not used. The receiver needs a clock that goes with the data (CL1). |
| F006H | L (transmit data) | Console output |
| F007H | F | |
| F008H | OPC | Output port C: the register value is written to the pins |
| F009H | G | Serial clock select: **02H** (internal clock, ΦOS÷128: 9600 Bd) |
| F00AH | MSK | Interrupt mask: enable IF1 for the console receive |
| F00BH | IF | Interrupt flags |
| F00CH | DDA | Direction of port A (1 = output) |
| F00DH | DDB | Direction of port B |
| F00EH | OPA | Port A data |
| F00FH | OPB | Port B data |

The register bits are in [`rtl/cpm5801_pkg.vhd`](../rtl/cpm5801_pkg.vhd). The specification of the chip is in `pc1500/components/doc/LH5810_specification.md`.

## Ports

| Pin | Bit | Direction | Signal |
|---|---|---|---|
| PA0-PA7 | | out | Printer data (the parallel port J4) |
| PB0 | 0 | in | SD card MISO |
| PB1 | 1 | in | SD card detect (low = a card is in) |
| PB2 | 2 | in | Printer BUSY |
| PB3 | 3 | in | Aux receive (RX of the second serial line) |
| PB7 | 7 | in | **Console receive** (RX). The start bit gives an interrupt. |
| PB4-PB6 | | spare | J5 |
| PC0 | 0 | spare | J5 |
| PC1 | 1 | out | SD SCK |
| PC2 | 2 | out | SD MOSI |
| PC3 | 3 | out | SD /CS |
| PC4 | 4 | out | Printer /STROBE |
| PC5 | 5 | out | Aux transmit (TX of the second line, by software) |
| PC6 | 6 | out | LED |
| PC7 | 7 | out | Console /RTS |

## Console

**Transmit** uses the serial output of the chip, SD0 (pin 51): 8 data bits, no parity, 2 stop bits. Write 02H to G, then write each byte to L and wait for the flag `IF_TD` (set when a transmit ends, reset by a write to L) before the next byte. The line goes through U11 (a Schmitt inverter) and the 74LVC125 to the console connector J2 (FTDI cable). Check the polarity at J2 on the board (the schematic gives the TTL idle-high line).

**Receive** is software. The LH5810 receiver needs a clock (CL1) that is synchronous with the data, so it can not be a normal UART. The console input is wired to PB7 and the interrupt works like this:

1. The line idles high. The start bit is a falling edge. The pull-down on CL1 and the pull-up on SD1 (R11, R12) keep the unused serial inputs quiet.
2. The edge of PB7 sets IF1 and the INT output drives MI. The handler at FFF8H reads PB7 at the middle of each bit. At 9600 Bd one bit is 128 ΦOS periods.
3. The handler stores the byte in a small queue. The BIOS `CONST` and `CONIN` read the queue.

The rate depends on the number of machine cycles of each instruction. The table of cycles is not in the repository, so the loop must be **calibrated on the real chip with an oscilloscope**. The CPU model `cpu5801` is not cycle-accurate, so a simulation cannot check it (see [rtl.md](rtl.md)).

If 9600 Bd is too fast for the receive, lower it (the transmit uses G = other value and the PC side uses the same rate).

## Aux, punch, reader, printer

- **LST:** port A (data), PC4 (/STROBE), PB2 (BUSY). The BIOS puts the byte on A, pulses /STROBE low, and waits for BUSY.
- **PUN:** PC5 by software (the aux TX), 8N2 at the same rate.
- **RDR:** PB3 by software, with the same timing as the console receive but polled.

## microSD

The card is used in SPI mode 0 and runs from the 3.3 V regulator. The signals go through the level shifters U12 and U13 (74LVC125 and 74AHCT1G125): SCK, MOSI and /CS are outputs of port C, MISO comes back to PB0.

| Signal | Port bit |
|---|---|
| SCK | PC1 |
| MOSI | PC2 |
| /CS | PC3 |
| MISO | PB0 |
| Card detect | PB1 |

The software does the clock by writing OPC for each bit. The card starts at ≤ 400 kHz (the software is slower than that without trying) and with 74 clocks with /CS high, then CMD0, CMD8, ACMD41 (loop), CMD58, and CMD17 / CMD24 for a block of 512 bytes (SDHC addressing by block).

### Layout on the card

This is the layout of the boot ROM of this board (`sw/boot.asm`). The nano board has its disks in files on a FAT32 card (`nano1500/doc/cpm.md`).

The card has no file system for CP/M. The four disks are fixed areas, with the block addresses (LBA) of 512 bytes:

| Disk | First block | Blocks | Format |
|---|---|---|---|
| A: floppy | 0 | 501 | 77 tracks of 26 sectors of 128 bytes, 3 system tracks |
| B: floppy | 1024 | 501 | the same, no system tracks used |
| D: floppy | 2048 | 501 | the same |
| C: hard disk | 4096 | 16384 | 8 MB |

A CP/M sector of 128 bytes is a quarter of a card block, so the BIOS reads a block into its 512-byte buffer and moves 128 bytes (deblocking). A write reads the block, changes 128 bytes, and writes it back. The images of the emulator (`.img`) are written to the card at these places with `dd` and no change.

The boot reads the 78 sectors of the system tracks (3 × 26 = 20 blocks, rounded up) to D800H and jumps to F300H as the emulator boot does.
