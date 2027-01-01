; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; The RAM of the disk interface of the nano board, 9800H-9FFFH in ME1, and
; the disk entry of the boot ROM. The boot ROM and the BIOS share them, so
; a change here needs a new bitstream and a new A.IMG.
;
;   9800H  BUF, a block of a disk       9C20H  the screen (nano_vid.inc)
;   9D00H  VP, the disk variables       9E00H  FBUF, a sector of the FAT

BUF     =       0x9800          ; 512 bytes
VP      =       0x9D00          ; FFH at the start
FBUF    =       0x9E00          ; 512 bytes

SDARG   =       VP+0x00         ; 4  card sector, and command argument
HOFF    =       VP+0x04         ; 1  must follow SDARG
T       =       VP+0x08         ; 4  a cluster
VFAT    =       VP+0x0C         ; 4  first sector of the FAT
VDATA   =       VP+0x10         ; 4  sector where cluster 0 would be
FLBA    =       VP+0x14         ; 4  the sector in FBUF
IDX     =       VP+0x18         ; 2  the block, in clusters
SPC     =       VP+0x1A         ; 1  sectors per cluster
SHIFT   =       VP+0x1B         ; 1  its logarithm
FNUM    =       VP+0x1C         ; 1
FDRV    =       VP+0x20         ; 1  DISKIO: drive
FBLK    =       VP+0x21         ; 2  DISKIO: block of 512 bytes
FOK     =       VP+0x24         ; 4  for each drive: 0 = it has an image
FTAB    =       VP+0x40         ; 10 records of 16 bytes (fatdisk.inc)

DISKIO  =       0xF800          ; in the ROM, with PV = 0
