/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   keys.c - getch(), kbhit() and getk(). */

#include <conio.h>
#include <cpm.h>

int getch (void)
{
    return cpm_bios_conin ();
}

int kbhit (void)
{
    return cpm_bios_const ();
}

int getk (void)
{
    return cpm_bios_const () ? cpm_bios_conin () : 0;
}
