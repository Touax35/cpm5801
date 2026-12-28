; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; A stand-in for the CCP, for the BDOS tests: the BIOS cold boot ends
; here, and the stub starts the test program in the TPA.

        .title  ccpstub
        .include "cpm.inc"

        .area   CODE (ABS)
        .org    CCP
        JMP     0x0100
