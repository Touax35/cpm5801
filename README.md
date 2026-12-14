# CP/M-5801

CP/M 2.2 for the Sharp LH5801, the CPU of the Sharp PC-1500, on an emulated machine built for it.

SPDX-License-Identifier: GPL-3.0-or-later
Copyright (C) 2026 Lionel Tchernatinsky

The CPU is the Sail model of [sail-lh5801](https://github.com/Touax35/sail-lh5801), a submodule of this repository (the strict LH5801 on the flat bus). The assembler is [ASLH5801](https://github.com/Touax35/aslh5801), the LH5801 port of ASxxxx 6, a submodule in `tools/aslh5801`. The machine around the CPU and the OS are here.

## Status

| Part | State |
|---|---|
| Machine (`host/`) | Works: 64 KB RAM, I/O registers in ME1, console, IBM 3740 disk images, boot ROM overlay |
| Assembler | ASLH5801 (`aslh5801` and `aslink`), built by `make` from the submodule |
| BIOS | To do |
| BDOS, CCP | To do: translation of the Digital Research 8080 sources |

## Build and test

```bash
git submodule update --init
make                 # build/cpm5801
make test            # assemble and run test/*.asm
```

Prerequisites: those of the sail-lh5801 core (Sail, z3, GMP, a C compiler). The Makefile finds Sail through opam, or takes `SAIL=` and `SAIL_DIR=`.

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
| `AUX_DATA` | F003H | reader / punch (`punch.txt`) |
| `DSK_DRIVE` | F010H | 0 = A: to 15 = P: |
| `DSK_TRACK` | F011H-F012H | track, high byte first |
| `DSK_SECTOR` | F013H-F014H | physical sector, from 1 |
| `DSK_DMA` | F015H-F016H | 128-byte buffer in ME0 |
| `DSK_CMD` | F017H | 1: read, 2: write. Done at once |
| `DSK_STATUS` | F018H | 0: OK, else an error code |
| `ROM_OFF` | F01FH | any write removes the boot ROM |
| `EMU_EXIT` | F0FFH | any write stops the emulator; the value is the exit code |

Disks are IBM 3740 images (77 tracks, 26 sectors of 128 bytes), the reference format of CP/M 2.2: cpmtools reads and writes them as `ibm-3740`. A missing image is created, formatted (E5).

```
build/cpm5801 [--rom FILE] [--drive X=IMAGE] [--ro X=IMAGE]
              [--load ADDR,FILE] [--hex FILE] [--pc ADDR]
              [--max-steps N] [--trace]
```

## The assembler

The sources use the ASxxxx syntax of ASLH5801 (see `tools/aslh5801/aslh5801/README.md`): `LDI A,#0x41`, `STA #(CON_DATA)` (ME1), `LDI XH,#>msg`, `BCH label`, `LOP .+2-label`. The tests are linked to Intel HEX with `aslink -i`, which the emulator loads with `--hex`.

```bash
make build/hello.hex     # test/hello.asm -> build/hello.hex, .lst, .rst
```
