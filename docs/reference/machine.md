# Machine reference

CP/M-5801 runs on an emulated machine, `build/cpm5801`. The machine has an LH5801 CPU, 128 KB of memory and a boot ROM. Its devices are a console, a printer, a paper tape reader, a punch and four disk drives. This page describes the hardware and the command line of the emulator.

## The CPU

The CPU is the Sail model of the `sail-lh5801` project, a submodule of this repository. Sail is a language for the definition of instruction sets. The build compiles the model to C. The model is the strict LH5801 of the Sharp manual, on a flat bus. It has no PC-1500 hardware.

## Memory

The LH5801 has two memory spaces of 64 KB, ME0 and ME1. An instruction with `#`, such as `LDA #(X)`, uses ME1. The other instructions use ME0.

| Space | Addresses | Contents |
|---|---|---|
| ME0 | 0000H-FFFFH | 64 KB of RAM. The memory of CP/M. |
| ME0 | F800H-FFFFH | At reset, the boot ROM covers this area for reads. A write to `ROM_OFF` removes it. Writes always go to the RAM. |
| ME1 | F000H-F0FFH | The I/O registers |
| ME1 | The rest | 64 KB of RAM, not used by CP/M |

## I/O registers

The I/O registers are in ME1. A 16-bit register has its high byte at the lower address. The file `host/cpm_io.h` (for C) and the file `os/io.inc` (for the assembler) give the same names.

| Register | Address | Read | Write |
|---|---|---|---|
| `CON_STAT` | F000H | Bit 0: a key is ready. Bit 1: the console can print. | |
| `CON_DATA` | F001H | The next key. Waits for a key. | Prints the character |
| `LST_DATA` | F002H | | Adds the character to `printer.txt` |
| `AUX_DATA` | F003H | The next byte of `reader.txt`, or 1AH after its end | Adds the byte to `punch.txt` |
| `DSK_DRIVE` | F010H | | The drive: 0 = A: to 15 = P: |
| `DSK_TRACK` | F011H-F012H | | The track, from 0 |
| `DSK_SECTOR` | F013H-F014H | | The physical sector, from 1 |
| `DSK_DMA` | F015H-F016H | | The address of the 128-byte buffer in ME0 |
| `DSK_CMD` | F017H | | 1: read a sector. 2: write a sector. The command ends immediately. |
| `DSK_STATUS` | F018H | The result of the last command | |
| `ROM_OFF` | F01FH | | Any value removes the boot ROM |
| `EMU_EXIT` | F0FFH | | Stops the emulator. The value is the exit code. |

The disk status codes:

| Code | Meaning |
|---|---|
| 0 | No error |
| 1 | No disk in the drive |
| 2 | The track or the sector is out of range |
| 3 | The image file gave an error |
| 4 | The disk is read-only |
| 5 | The command is not 1 or 2 |

The files `printer.txt`, `punch.txt` and `reader.txt` are in the directory where the emulator runs.

## Console

On a terminal, the emulator puts the terminal in raw mode. Each key goes to CP/M at once, and CP/M does its own echo. Ctrl-C goes to CP/M. Ctrl-\ stops the emulator.

The console input can also come from a pipe or a file, for example in the tests. The emulator then changes LF to CR. At the end of the input, it stops. With such input, all keys are ready at the start. CP/M reads the console status while it prints. A ready key at that time stops the output, and CP/M loses the next command. So with a pipe, the console status shows a key only to a program that waits for a key. Such a program reads the status 1000 times without an output.

## Disks

The emulator selects the geometry from the size of the image:

| Kind | Geometry | Image size | Drives |
|---|---|---|---|
| Floppy disk | IBM 3740: 77 tracks of 26 sectors of 128 bytes | 256,256 bytes | A:, B:, D: |
| Hard disk | 512 tracks of 128 sectors of 128 bytes | 8 MB | C: |

If the image file does not exist, the emulator makes it. It fills a new image with E5H, the code of an empty directory. `--drive` makes a floppy disk, and `--hd` makes a hard disk.

The BIOS gives CP/M these disk parameters:

| Parameter | Floppy disk | Hard disk |
|---|---|---|
| Sectors for each track (SPT) | 26 | 128 |
| Block size | 1 KB (BSH 3, BLM 7) | 4 KB (BSH 5, BLM 31) |
| Extent mask (EXM) | 0 | 1 |
| Blocks (DSM + 1) | 240 | 2048 |
| Directory entries (DRM + 1) | 64 | 1024 |
| Directory blocks (AL0) | 2 (C0H) | 8 (FFH) |
| Check vector (CKS) | 16 | 0: a fixed disk |
| System tracks (OFF) | 3 | 0 |
| Sector skew | 6 | None |

The floppy disks have 3 system tracks, one more than the IBM 3740 format of 8080 CP/M. The LH5801 code of the system is larger than the 8080 code.

cpmtools reads and writes the images. The file `os/diskdefs` defines the formats `cpm5801` (floppy disk) and `cpm5801-hd` (hard disk).

## Boot

At reset, the CPU reads the reset vector at FFFEH-FFFFH. With `--rom`, that vector is in the boot ROM. The boot sequence is:

1. The boot ROM reads the 3 system tracks of A: (78 sectors) to D800H-FEFFH.
2. The boot ROM jumps to the cold boot entry of the BIOS at F300H.
3. The BIOS removes the ROM, sets the vectors at FF00H-FFFFH and page zero, and shows the sign-on message.
4. The BIOS jumps to the CCP at D800H.

A warm boot reads the CCP and the BDOS again (54 sectors) from A:.

## Command line

```
build/cpm5801 [options]
```

| Option | Action |
|---|---|
| `--rom FILE` | Loads the boot ROM at F800H-FFFFH. A name that ends in `.hex` is an Intel HEX file. Other files are binary. |
| `--drive X=IMAGE` | Attaches a floppy disk image to drive X (A to P) |
| `--ro X=IMAGE` | The same, read-only |
| `--hd X=IMAGE` | Attaches an 8 MB hard disk image. CP/M-5801 has its hard disk in C:. |
| `--load ADDR,FILE` | Writes the binary FILE into ME0 at ADDR |
| `--hex FILE` | Writes the Intel HEX FILE into ME0 |
| `--pc ADDR` | Starts at ADDR, not at the reset vector. Write ADDR in C syntax: `0x0100`. |
| `--sysgen X` | Writes D800H-FEFFH of ME0 to the system tracks of drive X, then stops. Use it after `--hex` or `--load`. |
| `--max-steps N` | Stops after N instructions, with exit code 4 |
| `--trace` | Prints the address and the registers before each instruction, on the error output |

The exit codes:

| Code | Meaning |
|---|---|
| 0 | Normal end: the end of the console input, or a write of 0 to `EMU_EXIT` |
| 1 | A file that the emulator cannot read or write |
| 2 | A command line error. The emulator shows the options. |
| 3 | The CPU found an illegal opcode. The emulator shows its address. |
| 4 | The `--max-steps` limit stopped the emulator |
| Other | The value written to `EMU_EXIT` |

Examples:

```bash
# Make a system disk from the CCP, the BDOS and the BIOS
build/cpm5801 --drive A=a.img --hex build/os/ccp.hex --hex build/os/bdos.hex \
  --hex build/os/bios.hex --sysgen A

# Start CP/M from that disk, with a hard disk in C:
build/cpm5801 --rom build/os/boot.hex --drive A=a.img --hd C=c.img

# Run a test program at 0100H, without CP/M
build/cpm5801 --hex build/test/hello.hex --pc 0x0100
```
