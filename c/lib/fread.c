/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   fread.c - fread() and fwrite(). */

#include <stdio.h>

unsigned int fread (void *p, unsigned int size, unsigned int n, FILE *f)
{
    unsigned char *q = p;
    unsigned int done, i;
    int c;

    for (done = 0; done < n; done++)
        for (i = 0; i < size; i++) {
            c = fgetc (f);
            if (c == EOF)
                return done;
            *q++ = c;
        }
    return done;
}

unsigned int fwrite (const void *p, unsigned int size, unsigned int n, FILE *f)
{
    const unsigned char *q = p;
    unsigned int done, i;

    for (done = 0; done < n; done++)
        for (i = 0; i < size; i++)
            if (fputc (*q++, f) == EOF)
                return done;
    return done;
}
