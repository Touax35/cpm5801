# The CP/M-5801 machine (hardware)

SPDX-License-Identifier: GPL-3.0-or-later
Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)

This directory has what you need to build the CP/M-5801 machine as hardware: the details for an RTL model, and the KiCad project for the board.

The machine is an LH5801 CPU (the CPU of the Sharp PC-1500) with an LH5810 I/O controller, 128 KB of static RAM, a 2 KB boot ROM, a console on a serial cable and a microSD card for the disks. It uses the parts of the PC-1500, and runs on 3 AA cells.

Status: **version 0.2.** The RTL boots in simulation (`tools/cpm5801_sim.sh`: banner, SD card, load, `ROM_OFF`, RAM, interrupt). The board is not built. The schematic is complete and passes ERC. The PCB layout does not exist yet, and some LH5801 pins are not certain (see [doc/cpu-interface.md](doc/cpu-interface.md)). The software of this repository (`os/`) does not run on this machine yet: it talks to the registers of the emulator, which this board does not have (see [doc/software.md](doc/software.md)).

## Read in this order

| Document | Content | For |
|---|---|---|
| [doc/architecture.md](doc/architecture.md) | Blocks, how this machine differs from the emulator | everyone |
| [doc/memory-map.md](doc/memory-map.md) | Address spaces, address decoding, boot ROM overlay, reset | RTL and PCB |
| [doc/cpu-interface.md](doc/cpu-interface.md) | LH5801 pins, bus cycle, clock, reset; where the sources disagree | RTL and PCB |
| [doc/io.md](doc/io.md) | LH5810 registers and ports, console, aux, printer, microSD | RTL and software |
| [doc/software.md](doc/software.md) | What the boot ROM and the BIOS must change | software |
| [doc/rtl.md](doc/rtl.md) | How to build the RTL model from the `pc1500` repository, and how to test it | RTL |
| [doc/pcb.md](doc/pcb.md) | Bill of materials, power, layout rules, checks before you order a board | PCB |

## Files

| Path | Content |
|---|---|
| `rtl/` | The RTL of the board (`cpm5801_core`, decoder, RAM, boot ROM, constants), built on the `pc1500` chips |
| `sw/` | The boot ROM of this board and a test payload (assembly) |
| `tb/` | Testbench and an SD card model |
| `kicad/` | The KiCad 7 project (`cpm5801.kicad_pro`): six sheets, with its own symbols |
| `tools/cpm5801_sim.sh` | Builds and runs the RTL simulation (about 15 s): `machine/tools/cpm5801_sim.sh` |
| `tools/mksw.sh`, `mkbootrom.py`, `mksdhex.py` | Assemble the boot ROM, make the ROM package and the card contents |
| `tools/gen_schematic.py` | The program that writes the `.kicad_sch` files |
| `tools/check_pins.py` | Compares the pins of the standard parts with the KiCad library |
| `tools/check_netlist.py` | A small electrical check of a KiCad netlist |

## Change the schematic

The `.kicad_sch` files are generated. A connection is a global label on the end of a pin, so the schematic has no wires. To change it, change `tools/gen_schematic.py` and run it from the root of the repository:

```bash
python3 machine/tools/gen_schematic.py
kicad-cli sch export netlist --format kicadxml -o /tmp/net.xml machine/kicad/cpm5801.kicad_sch
python3 machine/tools/check_netlist.py /tmp/net.xml
python3 machine/tools/check_pins.py        # needs the KiCad symbol libraries
```

You can also open the project in KiCad and go on by hand. The generator then overwrites your changes. The text in the schematic is in French.

## Sources

- `pc1500/datasheets/Chapter_2_LH5801_Complete.md`: the LH5801 chapter (pins, interrupts, timer).
- `pc1500/components/doc/LH5810_specification.md` and `lh5810.pdf`: the LH5810.
- `pc1500/devices/pc1500/doc/LH5801_bus_timing.md` and `PC1500_connections.md`: the bus cycle and the PC-1500 board.
- `host/cpm_machine.c`, `host/cpm_io.h`, `os/`: the emulator and the system that this machine must run.
