# LH5801 interface

## Pins used on this board

Numbers are for the 80-pin flat package of the PC-1500 (see "Open points").

| Pin | Name | Direction | Connected to |
|---|---|---|---|
| 1 | RESET | in, active high | RESET net (also LH5810 pin 44) |
| 3, 4, 6 | BRQ, BFI, BFO | in, in, out | 10k pull-down each. The bus-request feature is not used. |
| 5, 10 | VGG | | Jumpers JP5, JP17: default GND |
| 29, 30 | ME1 / ME0 | out | Jumpers JP3, JP4. Default per Chapter 2: pin 30 = ME0, pin 29 = ME1. |
| 48, 49 | AD8 / GND | | Jumpers JP15, JP16. Default per the PC-1500 manual: 48 = GND, 49 = AD8. |
| 50-56 | AD9-AD15 | out | Address bus |
| 57 | NC | | |
| 59 | PΦ | out | Not used (the LH5810 gets ΦOS) |
| 62 | ΦOS | in | System clock, from the crystal oscillator |
| 65 | WAIT | in, active high | LH5810 WAIT output |
| 66-73 | IN7..IN0 | in | Header J1, with the pull-down array RN1 (8 × 10k). Free for the user. |
| MI | Maskable interrupt | in | LH5810 INT, with a 10k pull-down |
| NMI | | in | Pull-down R8 (10k). Not used. |

The data and low address pins are on the same numbers as the PC-1500 board; read them from the `pc1500` repository (`devices/pc1500/doc/PC1500_connections.md`).

## Clock

The crystal is 2.4576 MHz. The LH5801 divides the crystal (÷2) and ΦOS, the system clock, is 1.2288 MHz in the PC-1500 design. A machine cycle is 2 ΦOS periods. This gives the serial rate 9600 Bd with the LH5810 divider ÷128 (1.2288 MHz / 128 = 9600).

Check on the first board that ΦOS is 1.2288 MHz and not 2.4576 MHz, and if it is not, change `XTAL_HZ` in the package and the divider (`G`).

## Bus cycle

The edges are F0, R1, F1, R2. WAIT is sampled at the falling edges. The details and the waveforms are in `pc1500/devices/pc1500/doc/LH5801_bus_timing.md`. For this board:

- The address and R/W are stable before ME0 or ME1 rises.
- The RAM is selected by /RAM_CE1 and CE2 together, and is written while R/W is low and CE2 is high.
- The LH5810 and the flip-flop `ROMEN` use R/W, ME0, ME1 and the address as above.
- WAIT is not needed for a 55 ns RAM and a 150 ns ROM at 1.2288 MHz. The LH5810 WAIT output is connected for completeness. W0 and W1 are tied to GND (no wait states).

## Interrupts

| Vector (high byte first) | Source |
|---|---|
| FFF8H | MI: the LH5810 INT line |
| FFFAH | Timer (internal) |
| FFFCH | NMI (not used) |
| FFFEH | Reset |

After `ROM_OFF` the vectors are in RAM, so the BIOS must write them (page FF00H-FFFFH). The boot ROM must not use interrupts, because MI is masked at reset.

## Open points: where the sources disagree

The pins below come from three sources that do not agree. The default of each jumper follows one source. **Check them on a real PC-1500 (continuity from the chip to the memory) or on a legible scan before you order the PCB.**

| Point | Chapter 2 of the LH5801 manual | PC-1500 technical reference (OCR) | Default on the board |
|---|---|---|---|
| ME0 and ME1 | 30 = ME0, 29 = ME1 | 30 = ME1, 29 = ME0 | Chapter 2 (JP3, JP4 A-C) |
| Pin 48 and 49 | 48 = AD8, 49 = ground | 48 = ground, 49 = AD8 | The manual (JP15, JP16) |
| Pins 5 and 10 | "ground" | LCD supply (VGG) | Ground (JP5, JP17 B-C) |
| Package | "76-pin DIP" | The PC-1500 board has an 80-pin flat package | The flat package. The footprint is not yet in the project. |

Chapter 2's own figure is not the same as its table (AD9 is on pin 49 in the figure), so the table is not safe either. If a pin is wrong, the jumpers let you correct it on the board without a new PCB, and the RTL needs no change (ME0 and ME1 are signals, not pins).

For the RTL the pin numbers do not matter. Only the signal names do.
