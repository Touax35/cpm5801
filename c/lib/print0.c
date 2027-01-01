/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   print0.c - cpm_printstring0(). */

#include <cpm.h>

void cpm_printstring0 (const char *s)
{
    while (*s)
        cpm_bios_conout (*s++);
}
