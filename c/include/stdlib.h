/* SPDX-License-Identifier: GPL-3.0-or-later
   Copyright (C) 2027 Lionel Tchernatinsky (lionel@tchernatins.ky)

   stdlib.h - the stdlib.h of SDCC, exit() and itoa(). exit() closes the files. */

#ifndef CPM_STDLIB_H
#define CPM_STDLIB_H

#include_next <stdlib.h>

void exit (int status);

#define itoa(value, s, radix) __itoa (value, s, radix)

#endif
