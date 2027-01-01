/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   parsefn.c - cpm_parse_filename(). */

#include <string.h>
#include <cpm.h>

unsigned char cpm_parse_filename (FCB *fcb, const char *name)
{
    unsigned char i = 0, end = 8, c;

    memset (fcb, 0, sizeof (FCB));
    memset (fcb->f, ' ', 11);
    if (name[0] && name[1] == ':') {
        c = name[0] & 0x5F;
        if (c < 'A' || c > 'P')
            return 0;
        fcb->dr = c - '@';
        name += 2;
    }
    while ((c = *name++) != 0) {
        if (c == '.') {
            if (end != 8 || i == 0)
                return 0;
            i = 8;
            end = 11;
            continue;
        }
        if (c >= 'a' && c <= 'z')
            c -= 32;
        if (c <= ' ' || strchr ("<>,;:=?*[]", c))
            return 0;
        if (i < end)
            fcb->f[i++] = c;
    }
    return fcb->f[0] != ' ';
}
