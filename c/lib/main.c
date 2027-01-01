/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   main.c - the main() that the startup code calls. It finds the free
   memory, makes argc and argv from the command tail, and calls the main()
   of the program, which tools/ccpm.py renames to cpm_main(). */

#include <stdlib.h>
#include <cpm.h>

#define STACK 768               /* bytes under the BDOS for the stack */
#define MAXARG 12

extern unsigned char __sdcc_heap[];
unsigned int __sdcc_heap_size;  /* malloc() of SDCC reads it */

unsigned char *cpm_ram, *cpm_ramtop;

static char tail[129];
static char *args[MAXARG + 1];

int cpm_main (int argc, char **argv);

void main (void)
{
    unsigned char n, i;
    unsigned char argc = 1;
    char *p = tail;

    cpm_ram = __sdcc_heap;
    cpm_ramtop = (unsigned char *) (((unsigned int) *(unsigned char *) 6 << 8) - STACK);
    __sdcc_heap_size = cpm_ramtop - cpm_ram;

    n = cpm_default_dma[0];
    for (i = 0; i < n; i++)
        tail[i] = cpm_default_dma[i + 1];
    args[0] = tail + n;         /* the name is not known: "" */
    for (;;) {
        while (*p == ' ')
            p++;
        if (!*p || argc == MAXARG)
            break;
        args[argc++] = p;
        while (*p && *p != ' ')
            p++;
        if (*p)
            *p++ = 0;
    }
    exit (cpm_main (argc, args));
}
