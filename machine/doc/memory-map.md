# Memory map and address decoding

## Address spaces

The LH5801 has two memory spaces of 64 KB. The CPU selects one with the outputs ME0 and ME1 during a bus cycle. Instruction fetches, the stack and the normal forms of the load and store instructions use ME0. The `#` forms (`LDA #(X)`, `STA #(ab)`) use ME1.

| Space | Addresses | Content |
|---|---|---|
| ME0 | 0000H-FFFFH | 64 KB of RAM: all of CP/M |
| ME0 | F800H-FFFFH | At reset the boot ROM covers this area **for reads**. Writes go to the RAM under it. `ROM_OFF` removes the ROM. |
| ME1 | F000H-F00FH | The LH5810. The register is selected by AD3-AD0. |
| ME1 | F010H-F01FH | `ROM_OFF`. A write to any address here removes the boot ROM. CP/M uses F01FH. |
| ME1 | The rest | RAM, not used by CP/M |

The boot ROM holds the reset vector at FFFEH-FFFFH. After `ROM_OFF` the same addresses read RAM, which the BIOS fills (page FF00H-FFFFH has the vector table).

## RAM

One 128 KB static RAM (AS6C1008, pins as the 628128). Its address input A16 is the CPU output ME1. So the first 64 KB are ME0 and the second 64 KB are ME1. A16 is also what makes ME0 and ME1 different spaces: no other logic is needed.

| RAM pin | Signal | Value |
|---|---|---|
| A0-A15 | AD0-AD15 | |
| A16 | ME1 | 0 = ME0 space, 1 = ME1 space |
| /CE1 | /RAM_CE1 | `NAND(/IO_PIO, /IO_ROMOFF, /ROM_CS)`: the RAM is off while the LH5810, `ROM_OFF` or the boot ROM answers |
| CE2 | RAM_CE2 | `DME0 + DME1` (from the LH5810) by default, or `ME0 + ME1` of the CPU (jumper JP9) |
| /OE | /RD | `NOT R/W` |
| /WE | R/W | |

CE2 is what gives the RAM the timing of a bus cycle: ME0 and ME1 are high for the whole cycle and the LH5810 makes DME0 and DME1 from them. With W0 = W1 = 0 (no wait condition) DME0 and DME1 are the same waveform as ME0 and ME1, one gate delay later. Check this on the real board: a write must not run over the change of the address (see [cpu-interface.md](cpu-interface.md), bus cycle).

## Decoding

| Signal | Equation | Meaning |
|---|---|---|
| /PAGE_F0 | `AD15..AD8 = F0H` (74HC688) | Page F0H |
| /IO_PIO | `ME1 and /PAGE_F0 and AD7 = 0 and AD6..AD4 = 000` (74HC138 output Y0) | F000H-F00FH, ME1: the LH5810 |
| /IO_ROMOFF | the same with AD6..AD4 = 001 (output Y1) | F010H-F01FH, ME1 |
| /ROM_CS | `NAND(ME0, AD15..AD11, ROMEN, R/W)` (74HC30) | A read of F800H-FFFFH in ME0 while ROMEN = 1 |
| ROMEN | Flip-flop (74HC74) | 1 at reset. A write to `/IO_ROMOFF` clears it. |

The boot ROM chip (AT28C64B, 8 KB) uses A0-A10 for the 2 KB. A11 and A12 are tied to GND. Its /CE and /OE are both /ROM_CS.

The LH5810 gets its chip select from the address lines, as on the PC-1500:

| LH5810 pin | Signal |
|---|---|
| CS0 (26) | AD12 |
| CS1 (27) | AD13 |
| CS2 (28) | /IO_PIO (active low) |
| RS0-RS3 (29-32) | AD0-AD3 |
| ME0, ME1 (34, 35) | ME0, ME1 of the CPU |
| R/W (33) | R/W of the CPU |
| W0, W1 (36, 37) | GND |

The chip is selected for CS2:CS1:CS0 = 0:1:1. AD12 and AD13 are 1 on page F0H, and /IO_PIO is 0 only on F000H-F00FH of ME1, so nothing else selects the chip. The RTL of the LH5810 (`components/rtl/LH5810.vhd`) also needs ME1 in the select (decision D9 of the `pc1500` plan): this is why the LH5810 ME1 pin is wired to the CPU.

## The ROM_OFF flip-flop

The flip-flop is a 74HC74. Its D input is tied to GND, its /PRE is /RESET (so it is set at reset) and its clock is `/IO_ROMOFF + R/W`, an OR gate. A write cycle to F010H-F01FH of ME1 has /IO_ROMOFF = 0 and R/W = 0, so the OR output is 0. At the end of the cycle one of the two inputs rises first, the OR output rises once, and the flip-flop loads 0. A read of the same addresses has R/W = 1 and gives no edge. After this the ROM is off until the next reset.

Rule for the RTL and for the board: the CPU raises R/W one clock before it changes the address and before ME falls (see the bus timing note in the `pc1500` repository). The OR output must not glitch on a read cycle.

## Reset

RESET is active high on the LH5801 and the LH5810 (see [cpu-interface.md](cpu-interface.md)). During reset ROMEN is 1. When RESET goes low, the CPU reads the reset vector at FFFEH-FFFFH from the boot ROM and starts there. The LH5810 and the CPU share the RESET net.
