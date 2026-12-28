# System alteration

This chapter tells you how to change CP/M-5801: a new device, a new disk format or new hardware. You change the sources on your computer and build the system again.

## The parts of the system

| Part | Source | Address | Where it is |
|---|---|---|---|
| Boot ROM | `os/boot.asm` | F800H-FFFFH | ROM |
| CCP | `os/ccp.asm` | D800H-E0FFH | System tracks |
| BDOS | `os/bdos.asm` | E100H-F2FFH | System tracks |
| BIOS | `os/bios.asm` | F300H-FEFFH | System tracks |

`os/cpm.inc` gives the addresses. `os/io.inc` gives the I/O registers. The file `host/cpm_io.h` holds the same register values for the emulator, so change both together.

Only the BIOS and the boot ROM depend on the hardware. The CCP and the BDOS call the hardware through the BIOS only. So a port to another LH5801 machine changes the BIOS, the boot ROM and the two include files.

## The CP/M system generation

A CP/M system for the 8080 uses MOVCPM to move the system to a new memory size, and SYSGEN to write it to a disk. CP/M-5801 does these tasks in the build:

| Task on the 8080 | In CP/M-5801 |
|---|---|
| Change the memory size (MOVCPM) | Change the addresses in `os/cpm.inc`, then build |
| Assemble the CBIOS | `make os` |
| Write the system tracks (SYSGEN) | `make sysgen`, or the option `--sysgen` of the emulator |
| Write the boot loader to track 0 | Not necessary: the boot ROM holds the loader |

If you move the CCP, the BDOS or the BIOS, keep these rules:

- The CCP, the BDOS and the BIOS follow each other, and each one starts on a multiple of 100H.
- The system tracks must hold all bytes from the start of the CCP to FEFFH.
- The warm boot reads the bytes from the start of the CCP to the start of the BIOS.
- FF00H to FFFFH holds the vectors of the LH5801.

## The cold boot

1. The reset vector at FFFEH points into the boot ROM.
2. The boot ROM reads the 3 system tracks of A:, 78 sectors in physical order, to D800H-FEFFH.
3. It jumps to the BIOS cold boot entry at F300H.
4. The BIOS writes to `ROM_OFF`, so that F800H-FFFFH becomes RAM.
5. The BIOS sets the vectors, the I/O byte, the current drive and page zero, and prints the sign-on message.
6. It jumps to the CCP with the current drive in UL.

A warm boot reads the CCP and the BDOS again from tracks 0 and 1. Then it sets page zero and jumps to the CCP.

## The BIOS entries

The BIOS starts with 17 jumps of 3 bytes. Keep their order. The registers replace the registers of the 8080 BIOS: UL for C, U for BC, Y for DE, X for HL.

| Entry | Offset | Your routine must |
|---|---|---|
| BOOT | 00H | Initialize the hardware and page zero, then go to the CCP with the drive in UL |
| WBOOT | 03H | Load the CCP and the BDOS again, set page zero, go to the CCP |
| CONST | 06H | Return A = FFH if a key is ready, else 0 |
| CONIN | 09H | Wait for a key and return it in A, with bit 7 clear |
| CONOUT | 0CH | Send the character in UL |
| LIST | 0FH | Send UL to the printer |
| PUNCH | 12H | Send UL to the punch |
| READER | 15H | Return the next character in A, or 1AH at the end |
| HOME | 18H | Set the track to 0 |
| SELDSK | 1BH | Return in X the address of the DPH of drive UL, or 0 |
| SETTRK | 1EH | Keep the track in U |
| SETSEC | 21H | Keep the sector in U |
| SETDMA | 24H | Keep the buffer address in U |
| READ | 27H | Read one sector. Return A = 0, or 1 for an error. |
| WRITE | 2AH | Write one sector. UL gives the write type. Return A = 0 or 1. |
| LISTST | 2DH | Return A = FFH if the printer is ready, else 0 |
| SECTRAN | 30H | Return in X the physical sector of logical sector U, with the table at Y |

A BIOS entry can change A, X, Y, U and the flags. It returns with `RTN`.

## The disk parameter header

SELDSK returns the address of a DPH, a table of 16 bytes. All words in it have the low byte first.

| Offset | Name | Contents |
|---|---|---|
| 0 | XLT | Address of the sector translation table, or 0 |
| 2 | | 6 bytes for the BDOS |
| 8 | DIRBUF | A buffer of 128 bytes, shared by all drives |
| 10 | DPB | Address of the disk parameter block |
| 12 | CSV | Check vector of the drive, CKS bytes |
| 14 | ALV | Allocation vector of the drive, DSM/8+1 bytes |

## The disk parameter block

| Offset | Name | Contents |
|---|---|---|
| 0 | SPT | Records of 128 bytes on each track |
| 2 | BSH | Block shift: the block size is 128 times 2 to the power BSH |
| 3 | BLM | Block mask: 2 to the power BSH, minus 1 |
| 4 | EXM | Extent mask |
| 5 | DSM | Number of the last block |
| 7 | DRM | Number of the last directory entry |
| 9 | AL0, AL1 | One bit for each block of the directory, from bit 7 of AL0 |
| 11 | CKS | Directory sectors to check: (DRM+1)/4, or 0 for a fixed disk |
| 13 | OFF | Number of system tracks |

The extent mask depends on the block size and on DSM:

| Block size | EXM if DSM is below 256 | EXM if DSM is 256 or more |
|---|---|---|
| 1 KB | 0 | Not allowed |
| 2 KB | 1 | 0 |
| 4 KB | 3 | 1 |
| 8 KB | 7 | 3 |
| 16 KB | 15 | 7 |

## Add a disk or a format

1. In `os/bios.asm`, add a DPB, or use one that exists.
2. Add a DPH after `dph3`, and add its check vector and allocation vector.
3. Raise `NDISKS`.
4. Add the format to `os/diskdefs`, so that cpmtools reads the same disk.
5. Make sure that the BIOS and its buffers end below FF00H.
6. Run `make sysgen` and `make test`.

The emulator takes the geometry of a disk from the size of its image. A new geometry also needs a change of `host/cpm_machine.c`.

## Sector blocking

The disks of CP/M-5801 have sectors of 128 bytes, the record size of CP/M. So the BIOS reads and writes each record directly and ignores the write type.

A device with larger sectors, such as an SD card with 512 bytes, needs blocking and deblocking in the BIOS. READ and WRITE then work with a sector buffer, and they use the write type in UL to decide when to write the buffer:

| UL | Meaning |
|---|---|
| 0 | A normal write: the buffer can wait |
| 1 | A write to the directory: write the buffer now |
| 2 | The first record of a new block: do not read the sector first |

The [board design](../manual/hardware.md) has its own method for its card.

## Add a device driver

The console, printer, punch and reader routines of `os/bios.asm` each read or write one register. Change the routine and build. To change a driver while the system runs, see [Replace a device driver](../manual/software-details.md#replace-a-device-driver).

## The I/O byte

The byte at 0003H has four fields of 2 bits: console, reader, punch and list, from bit 0. CP/M-5801 ignores it. A BIOS that has more than one device for a logical device can read it in CONIN, CONOUT, LIST, PUNCH and READER.

## Test the change

```bash
make os
make sysgen
make test
```
