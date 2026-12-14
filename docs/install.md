# Installation

This page tells you how to build CP/M-5801 from its source and how to start it for the first time. CP/M-5801 is CP/M 2.2 for the Sharp LH5801 CPU. It runs on an emulated machine. The emulator is a program on your computer, `build/cpm5801`.

## What you need

The build runs on Linux and on macOS. You need these programs:

| Program | Used for | Debian or Ubuntu | macOS (Homebrew) |
|---|---|---|---|
| git | Getting the source and its submodules | `apt-get install git` | Comes with the Xcode tools |
| GNU make and a C compiler | Building the emulator and the assembler | `apt-get install build-essential` | `xcode-select --install` |
| Python 3 | The small build tools in `tools/` | `apt-get install python3` | `brew install python` |
| GMP | The run-time library of the CPU model | `apt-get install libgmp-dev` | `brew install gmp` |
| opam, Sail and z3 | Compiling the CPU model from Sail to C | `apt-get install opam z3`, then `opam install sail` | `brew install opam z3`, then `opam install sail` |
| cpmtools | Putting files on disk images from your computer | `apt-get install cpmtools` | `brew install cpmtools` |

Sail is the language of the CPU model. The model comes from the `sail-lh5801` project. Its file `sail-lh5801/PREREQUISITES.md` gives the tested versions.

cpmtools is optional, but most tests and `make run` need it. Without cpmtools, the system disk has no utilities, and `make test` skips the tests that use disk files.

## Get the source

1. Clone the repository with its submodules:

   ```bash
   git clone --recursive https://github.com/Touax35/cpm5801.git
   cd cpm5801
   ```

2. If you cloned without `--recursive`, get the submodules now:

   ```bash
   git submodule update --init
   ```

The two submodules are `sail-lh5801` (the CPU model) and `tools/aslh5801` (the ASLH5801 assembler).

## Build

Run these commands in the top directory of the repository:

```bash
make            # the emulator: build/cpm5801
make os         # the system: build/os/boot.hex, ccp.hex, bdos.hex, bios.hex
make utils      # the utilities: build/utils/*.com
```

The first `make` compiles the CPU model. This step takes some minutes. The Makefile finds Sail through opam. If opam does not give the correct Sail, give its paths to make:

```bash
make SAIL=/path/to/bin/sail SAIL_DIR=/path/to/share/sail
```

Use the same two variables with every `make` command that follows.

## Make sure that the build works

Run the tests:

```bash
make test
```

Each test prints `PASS`, `FAIL` or `SKIP`. All tests must show `PASS`. If cpmtools is not installed, some tests show `SKIP`.

## Start CP/M

```bash
make run
```

The first `make run` makes a system disk, `build/a.img`, with the system and the utilities on it. Then the emulator starts CP/M from that disk:

```
CP/M-5801 64K, BIOS 0.1

A>
```

`A>` is the prompt of CP/M. Type `DIR` and push Enter to see the files on drive A:.

The emulator also attaches two more disks. `build/b.img` is drive B:, an 8-inch floppy disk. `build/c.img` is drive C:, an 8 MB hard disk. If a disk image does not exist, the emulator makes an empty one.

To stop the emulator, push Ctrl-\ (Ctrl and backslash). Ctrl-C does not stop the emulator. CP/M uses Ctrl-C to go back to its prompt.

## Update the system disk

If you change the system or the utilities, put them on `build/a.img` again:

```bash
make sysgen
```

This command writes the new system to the system tracks and copies the utilities. It keeps the other files on the disk.

## Problems

| Problem | Cause and fix |
|---|---|
| `Error: Sail compiler not found` | make cannot find Sail. Install it with opam, or give `SAIL=` and `SAIL_DIR=` to make. |
| `Error: the sail-lh5801 submodule is empty` | The submodules are missing. Run `git submodule update --init`. |
| `cpmtools not found: no utilities on a.img` | cpmtools is not installed. Install it, then run `make sysgen`. |
| `cpm5801: illegal opcode at PC=...` | A program jumped to bytes that are not LH5801 code. The emulator stops. Start it again with `make run`. |

## Next steps

Read the [user guide](user-guide.md), then do the [first session tutorial](tutorials/01-first-session.md).
