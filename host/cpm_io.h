/*
SPDX-License-Identifier: GPL-3.0-or-later

Copyright (C) 2026 Lionel Tchernatinsky mailto:lionel@tchernatins.ky
*/

/* The I/O registers of CP/M-5801, in ME1. 16-bit registers are big endian,
   like the LH5801: the high byte at the lower address.
   os/io.inc gives the same names to the assembler. Keep both
   files in step. */

#ifndef CPM_IO_H
#define CPM_IO_H

#define IO_BASE          0xF000

#define IO_CON_STAT      0xF000  /* R: bit 0 key ready, bit 1 can send */
#define IO_CON_DATA      0xF001  /* R: read a key (waits). W: print */
#define IO_LST_DATA      0xF002  /* W: printer, appended to printer.txt */
#define IO_AUX_DATA      0xF003  /* R: reader (reader.txt, then ^Z). W: punch (punch.txt) */

#define IO_DSK_DRIVE     0xF010  /* 0 = A: ... 15 = P: */
#define IO_DSK_TRACK_H   0xF011
#define IO_DSK_TRACK_L   0xF012
#define IO_DSK_SECTOR_H  0xF013  /* physical sector, from 1 */
#define IO_DSK_SECTOR_L  0xF014
#define IO_DSK_DMA_H     0xF015  /* 128-byte buffer in ME0 */
#define IO_DSK_DMA_L     0xF016
#define IO_DSK_CMD       0xF017  /* W: 1 read, 2 write. Done at once */
#define IO_DSK_STATUS    0xF018  /* R: 0 OK, else an error code */

#define IO_ROM_OFF       0xF01F  /* W: any value removes the boot ROM */
#define IO_EXIT          0xF0FF  /* W: stop the emulator, value = exit code */

#define CON_RX_READY     0x01
#define CON_TX_READY     0x02

#define DSK_CMD_READ     1
#define DSK_CMD_WRITE    2

#define DSK_OK           0
#define DSK_ERR_NODRIVE  1
#define DSK_ERR_SEEK     2
#define DSK_ERR_IO       3
#define DSK_ERR_WPROT    4
#define DSK_ERR_CMD      5

/* Disk geometries: the image size tells them apart. */
#define FD_TRACKS        77      /* 8" floppy, IBM 3740: 250 KB */
#define FD_SECTORS       26
#define HD_TRACKS        512     /* hard disk: 8 MB */
#define HD_SECTORS       128
#define SECTOR_SIZE      128

#define ROM_BASE         0xF800
#define ROM_SIZE         0x0800

/* --sysgen: the system image (CCP, BDOS, BIOS) and its tracks. Same
   values as CCP and SYSTRK in os/cpm.inc. */
#define SYSGEN_BASE      0xD800
#define SYSGEN_TRACKS    3

#endif
