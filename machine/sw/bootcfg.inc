; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; What the boot ROM loads (see cpm.inc): the 3 system tracks of A: are 78 sectors of 128 bytes; they are
; at the start of the card. 78 sectors are 19.5 blocks, so 20 blocks of 512 bytes are read, to CCP. The last
; 256 bytes land in FF00H-FFFFH, which the BIOS fills afterwards.
        .include "cpm.inc"
LOADADR =       CCP
ENTRY   =       BIOS
NBLK    =       20
