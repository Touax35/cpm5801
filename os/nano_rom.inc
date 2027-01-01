; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; Call DISKIO of the boot ROM (see nano_ram.inc), with UL as it says. A = its
; result. Uses A, X, Y and U. The ROM covers F800H-FFFFH for reads while it
; runs, and the stack of the caller may be there. So this code and its own
; stack must be below F800H.

dskrom: LDX     S
        LDA     XH
        STA     (romsp)
        LDA     XL
        STA     (romsp+1)
        LDI     S,#romstk-1
        RPV
        SJP     DISKIO
        SPV
        STA     UL
        LDA     (romsp)
        STA     XH
        LDA     (romsp+1)
        STA     XL
        STX     S
        LDA     UL
        RTN
romsp:  .ds     2
        .ds     32
romstk:
