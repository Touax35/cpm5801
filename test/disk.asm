; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; Writes a 128-byte pattern to A: track 2 sector 5, reads it back to
; another buffer and compares.

        .title  disk
        .include "io.inc"
BUF1    =       0x0200
BUF2    =       0x0300
        .area   CODE (ABS)
        .org    0x0100

        LDI S,#0xFF00
        LDI XH,#>BUF1           ; BUF1 = 00, 01, ..., 7F
        LDI XL,#<BUF1
        LDI A,#0
        LDI UL,#127
fill:   SIN X
        INC A
        LOP .+2-fill

        LDI A,#0                ; drive A:, track 2, sector 5
        STA #(DSK_DRIVE)
        STA #(DSK_TRACK)
        STA #(DSK_SECTOR)
        LDI A,#2
        STA #(DSK_TRACK+1)
        LDI A,#5
        STA #(DSK_SECTOR+1)
        LDI A,#>BUF1
        STA #(DSK_DMA)
        LDI A,#<BUF1
        STA #(DSK_DMA+1)
        LDI A,#DSK_WRITE
        STA #(DSK_CMD)
        LDA #(DSK_STATUS)
        BZR fail

        LDI A,#>BUF2
        STA #(DSK_DMA)
        LDI A,#<BUF2
        STA #(DSK_DMA+1)
        LDI A,#DSK_READ
        STA #(DSK_CMD)
        LDA #(DSK_STATUS)
        BZR fail

        LDI XH,#>BUF1
        LDI XL,#<BUF1
        LDI YH,#>BUF2
        LDI YL,#<BUF2
        LDI UL,#127
cmp:    LIN X
        CPA (Y)
        BZR fail
        INC Y
        LOP .+2-cmp

        LDI XH,#>ok
        LDI XL,#<ok
        SJP pstr
        LDI A,#0
        SJP exit
fail:   LDI XH,#>bad
        LDI XL,#<bad
        SJP pstr
        LDI A,#1
        SJP exit
ok:     .ascii "disk OK"
        .db 13,10
        .ascii "$"
bad:    .ascii "disk FAIL"
        .db 13,10
        .ascii "$"
        .include "lib.inc"
