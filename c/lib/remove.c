/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   remove.c - remove() and rename(). */

#include <stdio.h>
#include <string.h>
#include <cpm.h>

int remove (const char *name)
{
    static FCB fcb;

    return cpm_parse_filename (&fcb, name) && cpm_delete_file (&fcb) != 0xFF ? 0 : -1;
}

int rename (const char *from, const char *to)
{
    static FCB fcb, new;

    if (!cpm_parse_filename (&fcb, from) || !cpm_parse_filename (&new, to))
        return -1;
    memcpy ((unsigned char *) &fcb + 16, &new, 16);
    return cpm_rename_file (&fcb) != 0xFF ? 0 : -1;
}
