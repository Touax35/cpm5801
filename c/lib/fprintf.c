/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   fprintf.c */

#include <stdarg.h>
#include <stdio.h>

static void out (char c, void *f) _REENTRANT
{
    fputc (c, (FILE *) f);
}

int fprintf (FILE *f, const char *format, ...)
{
    va_list ap;
    int n;

    va_start (ap, format);
    n = _print_format (out, f, format, ap);
    va_end (ap);
    return n;
}
