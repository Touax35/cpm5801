; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; Console output, then echo of the console input until '.'.

        .title  hello
        .include "io.inc"
        .area   CODE (ABS)
        .org    0x0100

        LDI S,#0xFF00
        LDI XH,#>msg
        LDI XL,#<msg
        SJP pstr
echo:   LDA #(CON_DATA)         ; waits for a key
        SJP putc
        CPI A,#'.
        BZR echo
        LDI A,#0
        SJP exit
msg:    .ascii "Hello from the LH5801"
        .db 13,10
        .ascii "$"
        .include "lib.inc"
