# CP/M-5801

CP/M 2.2 for the Sharp LH5801, the CPU of the Sharp PC-1500, on an emulated machine built for it.

SPDX-License-Identifier: GPL-3.0-or-later
Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)

The CPU is the Sail model in the sibling repository `sail5801` (the strict LH5801 on the flat bus). The assembler is `as5801`, the LH5801 port of ASxxxx 6, also a sibling repository. Both are expected next to this one (`../sail5801` and `../as5801`). The machine around the CPU and the OS are here.

## Documentation

The [documentation](docs/README.md) has an installation guide, a user guide, tutorials, references for the commands, the utilities, the programming interface, the ASM language and the machine, example programs, the internals and a maintenance guide.

## Status

| Part | State |
|---|---|
| Board (`machine/`) | Design package for a real board: KiCad schematic rev 0.2 (ERC clean), VHDL RTL that boots in simulation (`make rtl-sim`), boot ROM, SD card model, design documents. No PCB layout and no BIOS for the board yet. See [machine/README.md](machine/README.md) |
| Machine (`host/`) | Works: 64 KB RAM, I/O registers in ME1, console, IBM 3740 floppy images and an 8 MB hard disk, boot ROM overlay |
| Assembler | AS5801 (`as5801` and `aslink`), built by `make` in `../as5801` |
| Boot ROM (`os/boot.asm`) | Works: loads the 3 system tracks of A: and starts the BIOS |
| BIOS (`os/bios.asm`) | Works: the 17 CP/M 2.2 entries, 4 drives (A:, B:, D: floppies, C: hard disk), cold and warm boot. Tested without BDOS |
| BDOS (`os/bdos.asm`) | Works: hand translation of the DRI CP/M 2.2 BDOS, E100H-F2CDH. Console and file functions tested from TPA programs, disks exchanged with cpmtools |
| CCP (`os/ccp.asm`) | Works: hand translation of the DRI CP/M 2.2 CCP, D800H-E089H. DIR, ERA, TYPE, SAVE, REN, USER, drive change, and LH5801 `.COM` programs with their command tail and FCBs |
| Utilities (`utils/`) | LH5801 programs, put on `build/a.img` by `make run`/`make sysgen`: DUMP (from DRI's DUMP.ASM); STAT, PIP, SUBMIT, ED, DDT, ASM and LOAD (new, with the commands and output of their CP/M 2.2 versions). DDT has an LH5801 disassembler and ASM is a two-pass LH5801 assembler (NAME.ASM to NAME.HEX and NAME.PRN, the AS5801 syntax, ORG/EQU/DB/DW/DS/END); their tables are made by `tools/mkdistab.py` from the AS5801 instruction list. LOAD makes NAME.COM from NAME.HEX. CRACK is a game (`CRACK` or `CRACK seed`: find the 4-digit combination of a safe in 10 tries). TBASIC is Palo Alto Tiny BASIC 2.0 of Li-Chen Wang, translated from the 8080 source, with `BYE`, `SAVE` and `LOAD` ([docs/reference/tbasic.md](docs/reference/tbasic.md)) |
| C programs (`c/`, `tools/ccpm.py`) | Works: the SDCC of `../sdcc-pc1500` with a CP/M library (files, screen, BDOS). See [c/README.md](c/README.md) |
| Programs (`apps/`) | Zork I with the interpreter ZM, Colossal Cave, MazezaM, 2048, Cpmtris, the editor `qe`. See [apps/README.md](apps/README.md) |

## Build and test

```bash
make                 # build/cpm5801
make os              # build/os/: boot.hex (ROM), ccp.hex, bdos.hex, bios.hex
make test            # assemble and run test/*.asm (test/README.md)
make apps            # the programs of apps/ on build/apps.img (Zork I, Adventure, qe...), needs ../sdcc-pc1500
make test-apps       # play these programs and check the screen
make nano            # the boot ROM of the nano board, and a.img to d.img for its FAT32 card (build/nano/card)
make test-nano       # boot these images from FAT32 cards in the emulator
make rtl-sim         # simulate the board in VHDL (machine/), needs GHDL, ../cpu5801, ../pc1500
make run             # boot CP/M: A: is build/a.img, B: is build/b.img, C: build/c.img, D: build/apps.img (if it is there)
make run MHZ=3.375   # the same, at the speed of the nano board
make sysgen          # put a new system on build/a.img, keeping its files
```

Prerequisites: those of `sail5801` (Sail, z3, GMP, a C compiler). The Makefile finds Sail through opam, or takes `SAIL=` and `SAIL_DIR=`.

## The machine

| Space | Addresses | Contents |
|---|---|---|
| ME0 | 0000H-FFFFH | 64 KB of RAM. At reset a 2 KB boot ROM covers F800H-FFFFH for reads, until a write to `ROM_OFF` |
| ME1 | F000H-F0FFH | I/O registers ([host/cpm_io.h](host/cpm_io.h), [os/io.inc](os/io.inc)) |
| ME1 | the rest | 64 KB of RAM, free |

| Register | Address | Use |
|---|---|---|
| `CON_STAT` | F000H | bit 0: a key is ready. bit 1: can print |
| `CON_DATA` | F001H | read: a key (waits). write: print |
| `LST_DATA` | F002H | printer, appended to `printer.txt` |
| `AUX_DATA` | F003H | reader (`reader.txt`) / punch (`punch.txt`) |
| `DSK_DRIVE` | F010H | 0 = A: to 15 = P: |
| `DSK_TRACK` | F011H-F012H | track, high byte first |
| `DSK_SECTOR` | F013H-F014H | physical sector, from 1 |
| `DSK_DMA` | F015H-F016H | 128-byte buffer in ME0 |
| `DSK_CMD` | F017H | 1: read, 2: write. Done at once |
| `DSK_STATUS` | F018H | 0: OK, else an error code |
| `ROM_OFF` | F01FH | any write removes the boot ROM |
| `EMU_EXIT` | F0FFH | any write stops the emulator; the value is the exit code |

Disks are images in the IBM 3740 geometry (77 tracks, 26 sectors of 128 bytes, skew 6), with 3 system tracks instead of 2. cpmtools reads and writes them with the `cpm5801` entry of [os/diskdefs](os/diskdefs). A missing image is created, formatted (E5).

C: is a hard disk: an 8 MB image (`--hd C=IMAGE`) of 512 tracks of 128 sectors, with 4 KB blocks, 1024 directory entries and no system tracks, the largest disk of the CP/M 2.2 BDOS. cpmtools: the `cpm5801-hd` entry. The controller tells the two kinds apart by the size of the image.

With a piped console input (a script of commands), the console status shows a waiting key only to a program that polls it again and again without printing, so that CP/M does not take the next commands for typeahead (which would stop DIR or TYPE). From a terminal, keys show at once.

## The system

[os/cpm.inc](os/cpm.inc) gives the memory layout: TPA 0100H-D7FFH, CCP D800H, BDOS E100H, BIOS F300H, vectors FF00H. The CCP and the BDOS take more room in LH5801 code than in 8080 code, so the BDOS starts 900H above the CCP instead of 800H. The 3 system tracks hold D800H-FEFFH exactly. `--sysgen A` writes that part of memory to the system tracks of A:.

The BIOS takes the 8080 registers mapped on the LH5801: C is UL, BC is U, DE is Y, HL is X, A is A. CP/M data structures (DPH, DPB, FCB, directory) keep the 8080 byte order, low byte first; code addresses are high byte first, as the CPU reads them.

```bash
# a system disk from the CCP, the BDOS and the BIOS, then boot (make run)
build/cpm5801 --drive A=a.img --hex build/os/ccp.hex --hex build/os/bdos.hex \
  --hex build/os/bios.hex --sysgen A
build/cpm5801 --drive A=a.img --rom build/os/boot.hex
# put a file on it from the host
cpmcp -f cpm5801 a.img hello.txt 0:hello.txt
```

```
build/cpm5801 [--rom FILE] [--drive X=IMAGE] [--ro X=IMAGE]
              [--load ADDR,FILE] [--hex FILE] [--pc ADDR] [--sysgen X]
              [--card IMAGE] [--count]
              [--adm3a] [--mhz N] [--max-steps N] [--trace]
```

## The assembler

The sources use the ASxxxx syntax of AS5801 (see `../as5801/as5801/README.md`): `LDI A,#0x41`, `STA #(CON_DATA)` (ME1), `LDI XH,#>msg`, `BCH label`, `LOP .+2-label`. The tests are linked to Intel HEX with `aslink -i`, which the emulator loads with `--hex`.

```bash
make build/hello.hex     # test/hello.asm -> build/hello.hex, .lst, .rst
```
