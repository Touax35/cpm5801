; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; DEBUG.COM: a small program for the DDT test (see debug.in).

        .title  debug
        .area   CODE (ABS)
        .org    0x0100

        LDI     A,#0x12         ; 0100
        LDI     XH,#0x34        ; 0102
        LDI     XL,#0x56        ; 0104
        NOP                     ; 0106: the breakpoint
        LDI     A,#0x77         ; 0107
        BCH     next            ; 0109
        .db     0xFF
next:   LDI     UL,#12          ; 010C: BDOS 12 through DDT's 0005H
        SJP     0x0005          ; 010E
        RTN                     ; 0111
