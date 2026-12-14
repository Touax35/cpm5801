; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky
;
; Console output, then echo of the console input until '.'.

        INCLUDE "../os/io.inc"
        ORG 0100H
        LDI S,0FF00H
        LDI XH,HIGH(msg)
        LDI XL,LOW(msg)
        SJP pstr
echo:   LDA #(CON_DATA)         ; waits for a key
        SJP putc
        CPI A,'.'
        BZR echo
        LDI A,0
        SJP exit
msg:    DB "Hello from the LH5801",13,10,"$"
        INCLUDE "lib.inc"
