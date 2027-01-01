/*
SPDX-License-Identifier: GPL-3.0-or-later

Copyright (C) 2026 Lionel Tchernatinsky mailto:lionel@tchernatins.ky
*/

/* The disk interface of the nano board (nano1500/rtl/cpm), for --card: an
   LH5810 at 9000H-97FFH in ME1 and an SDHC card in SPI mode on an image
   file. */

#ifndef CPM_NANO_H
#define CPM_NANO_H

#include <stdint.h>

int nano_open(const char *card);
uint8_t nano_lh_read(unsigned rs);
void nano_lh_write(unsigned rs, uint8_t v);

#endif
