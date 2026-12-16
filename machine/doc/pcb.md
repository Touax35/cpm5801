# Printed circuit board

The KiCad project in [`kicad/`](../kicad/) is a **schematic only** (six sheets, version 0.2). It has no `.kicad_pcb`. This note lists what the board is made of and what you must do before you order it.

## Sheets

| Sheet | Content |
|---|---|
| `cpm5801.kicad_sch` | Top level: the five sheets |
| `cpu.kicad_sch` | LH5801, crystal, reset, pin jumpers, input header J1 |
| `mem.kicad_sch` | RAM, boot ROM, decoder, `ROMEN` flip-flop |
| `io.kicad_sch` | LH5810, console, aux, printer, extension header |
| `sd.kicad_sch` | microSD, 3.3 V regulator, level shifters |
| `alim.kicad_sch` | Battery, switch, boost converter |

## Bill of materials

| Ref | Part | Package in the schematic |
|---|---|---|
| U1 | Sharp LH5801 | **none yet** |
| U2 | Sharp LH5810 (or LH5811) | **none yet** |
| U3 | AS6C1008-55 (128 KB SRAM) | DIP-32 |
| U4 | AT28C64B (boot ROM) | DIP-28 |
| U5 | 74HC688 | DIP-20 |
| U6 | 74HC138 | DIP-16 |
| U7 | 74HC30 | DIP-14 |
| U8 | 74HC10 | DIP-14 (third gate not used) |
| U9 | 74HC32 | DIP-14 |
| U10 | 74HC74 | DIP-14 |
| U11 | 74HCT14 | DIP-14 |
| U12 | 74LVC125 | SOIC-14 |
| U13 | 74AHCT1G125 | SOT-23-5 |
| U14 | MCP1700-3302E (3.3 V) | SOT-23 |
| U15 | TPS63000 (buck-boost, 4.73 V) | VSON-10 |
| Q1 | DMG2305UX (reverse-polarity switch) | SOT-23 |
| Y1 | 2.4576 MHz crystal | HC49 |
| L1 | 2.2 µH | NR-40xx |
| J1 | IN0-IN7 header (CPU inputs) | 1×10 |
| J2 | Console (FTDI cable) | 1×6 |
| J3 | Aux (reader and punch) | 1×3 |
| J4 | Printer | 1×12 |
| J5 | LH5810 extension header | 1×8 |
| J6 | microSD socket with detect | Hirose DM3AT |
| BT1 | 3 × AA holder | see below |
| SW1, SW2 | Power slide switch, reset button | |
| JP3, JP4, JP5, JP9, JP15, JP16, JP17 | Solder jumpers, 3 pads | **none yet** |
| RN1, RN2 | 8 × 10k and 8 × 47k arrays | SIP-9 |
| R, C | Resistors and capacitors 0805 | Decoupling 100 nF at each chip |

The part values of the passives are in the schematic. The generator (`tools/gen_schematic.py`) is the source for them.

## Jumpers

| Jumper | Choice | Default |
|---|---|---|
| JP3, JP4 | ME0 and ME1 on pins 30 and 29 or the reverse | Chapter 2: A-C |
| JP15, JP16 | LH5801 pins 48 and 49: AD8 or GND | pin 48 = GND, pin 49 = AD8 |
| JP5, JP17 | LH5801 pins 5 and 10: VGG or GND | GND (B-C) |
| JP9 | RAM CE2 from DME0+DME1 of the LH5810 or ME0+ME1 of the CPU | LH5810 |

Use the footprint `SolderJumper-3_P1.3mm_Bridged12_Pad1.0x1.5mm` or `Bridged2Bar12` for the default setting, so a cut of the track changes it.

## Power

The 3 AA cells give 3.0-4.8 V. The TPS63000 makes 4.73 V, with R42 = 845k and R43 = 100k as the feedback. The MCP1700 makes 3.3 V from it for the card only. The chips (HC logic, LH5801, LH5810) run on 4.73 V.

The expected average current is 15-25 mA, which is 60-90 hours on alkaline cells. During an SD write the card takes up to 100 mA for a short time: C43 (100 µF) and C33 (10 µF) are there for this. This is an estimate and must be measured.

## Layout rules

- Keep the crystal and its two 22 pF capacitors close to the LH5801 pins, with a ground ring.
- Route the clock ΦOS to the LH5810 as a short track.
- 100 nF at each supply pin, and 10 µF at the CPU.
- Keep the SD tracks (SCK, MOSI, MISO, /CS) short and away from the crystal. Keep the switching converter (L1, U15) away from the crystal and the card.
- Two layers are enough. Put a ground plane on the bottom.

## Before you order a board

Do these in this order.

1. **Settle the pins** of [cpu-interface.md](cpu-interface.md) (ME0/ME1, pins 48 and 49, pins 5 and 10). The jumpers cover the choices, but the package and the pin numbers must be right.
2. **Draw the footprints** of the LH5801 and the LH5810 from their package drawings. The package of the LH5801 is not certain (80-pin flat package on the PC-1500, "76-pin DIP" in Chapter 2). Assign them to U1 and U2.
3. **Assign the jumper footprints** (see above).
4. **Fix the battery footprint.** The part is "3xAA" and its footprint is a 2×AA holder.
5. **Update the title blocks** (they still say version 0.1, 2026-12-14).
6. **Run the checks** that need KiCad, which were not run for this version:
   - open the project in KiCad 7 and run the electrical rules check (ERC);
   - `kicad-cli sch export netlist`, then `tools/check_netlist.py`;
   - `tools/check_pins.py` against the standard symbol libraries.
7. **Make the PCB** (`.kicad_pcb`) from the schematic, with the layout rules above, then run the design rules check (DRC).
8. Order the LH5801 and LH5810. They are no longer made: take them from PC-1500 boards or from a stock that you can verify.
