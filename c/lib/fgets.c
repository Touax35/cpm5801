/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   fgets.c */

#include <stdio.h>

char *fgets (char *s, int n, FILE *f)
{
    char *p = s;
    int c = 0;

    while (--n > 0 && c != '\n') {
        c = fgetc (f);
        if (c == EOF)
            break;
        *p++ = c;
    }
    *p = 0;
    return p == s ? 0 : s;
}
