/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   cpmfile.h - the FILE of the file functions (file.c). */

#include <cpm.h>

#define F_OPEN   0x01
#define F_WRITE  0x02
#define F_TEXT   0x04
#define F_EOF    0x08
#define F_ERR    0x10
#define F_DIRTY  0x20           /* buf has bytes that the disk does not */
#define F_LOADED 0x40           /* buf holds record rec */
#define F_CON    0x80

struct cpm_file {
    unsigned char flags;
    unsigned char pos;          /* next byte in buf, 0 to 127 */
    unsigned int rec;           /* the record of pos */
    unsigned int nrec;          /* records in the file */
    FCB fcb;
    unsigned char buf[128];
};
