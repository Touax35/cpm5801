/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   screen.c - the screen functions of conio.h. */

#include <conio.h>
#include <cpm.h>

static unsigned char reverse;

void scr_clear (void)
{
    cpm_bios_conout (0x1A);
}

void scr_goto (unsigned char x, unsigned char y)
{
    cpm_bios_conout (0x1B);
    cpm_bios_conout ('=');
    cpm_bios_conout (y + ' ');
    cpm_bios_conout (x + ' ');
}

void scr_reverse (unsigned char on)
{
    reverse = on ? 0x80 : 0;
}

void scr_putc (char c)
{
    cpm_bios_conout (c | reverse);
}

void scr_puts (const char *s)
{
    while (*s)
        scr_putc (*s++);
}
