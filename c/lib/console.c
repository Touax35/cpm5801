/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   console.c - putchar() and getchar(). Output goes to the BIOS, so the
   BDOS does not take keys from the program while it prints. Input is a
   line at a time, with the editing keys of the BDOS. */

#include <stdio.h>
#include <cpm.h>

int putchar (int c)
{
    if (c == '\n')
        cpm_bios_conout ('\r');
    cpm_bios_conout (c);
    return (unsigned char) c;
}

static unsigned char line[130];         /* size, count, text */
static unsigned char pos, have;

int getchar (void)
{
    unsigned char c;

    if (!have) {
        line[0] = 127;
        line[1] = 0;
        cpm_readline (line);
        cpm_bios_conout ('\r');
        cpm_bios_conout ('\n');
        line[line[1] + 2] = '\n';
        pos = 2;
        have = 1;
    }
    c = line[pos];
    if (c == 0x1A) {
        have = 0;
        return EOF;
    }
    pos++;
    if (c == '\n')
        have = 0;
    return c;
}
