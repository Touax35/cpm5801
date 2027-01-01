/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   fputs.c */

#include <stdio.h>

int fputs (const char *s, FILE *f)
{
    while (*s)
        if (fputc (*s++, f) == EOF)
            return EOF;
    return 0;
}
