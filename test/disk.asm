; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky
;
; Writes a 128-byte pattern to A: track 2 sector 5, reads it back to
; another buffer and compares.

        INCLUDE "../os/io.inc"
BUF1    EQU 0200H
BUF2    EQU 0300H
        ORG 0100H
        LDI S,0FF00H
        LDI XH,HIGH(BUF1)       ; BUF1 = 00, 01, ..., 7F
        LDI XL,LOW(BUF1)
        LDI A,0
        LDI UL,127
fill:   SIN X
        INC A
        LOP fill

        LDI A,0                 ; drive A:, track 2, sector 5
        STA #(DSK_DRIVE)
        STA #(DSK_TRACK)
        STA #(DSK_SECTOR)
        LDI A,2
        STA #(DSK_TRACK+1)
        LDI A,5
        STA #(DSK_SECTOR+1)
        LDI A,HIGH(BUF1)
        STA #(DSK_DMA)
        LDI A,LOW(BUF1)
        STA #(DSK_DMA+1)
        LDI A,DSK_WRITE
        STA #(DSK_CMD)
        LDA #(DSK_STATUS)
        BZR fail

        LDI A,HIGH(BUF2)
        STA #(DSK_DMA)
        LDI A,LOW(BUF2)
        STA #(DSK_DMA+1)
        LDI A,DSK_READ
        STA #(DSK_CMD)
        LDA #(DSK_STATUS)
        BZR fail

        LDI XH,HIGH(BUF1)
        LDI XL,LOW(BUF1)
        LDI YH,HIGH(BUF2)
        LDI YL,LOW(BUF2)
        LDI UL,127
cmp:    LIN X
        CPA (Y)
        BZR fail
        INC Y
        LOP cmp

        LDI XH,HIGH(ok)
        LDI XL,LOW(ok)
        SJP pstr
        LDI A,0
        SJP exit
fail:   LDI XH,HIGH(bad)
        LDI XL,LOW(bad)
        SJP pstr
        LDI A,1
        SJP exit
ok:     DB "disk OK",13,10,"$"
bad:    DB "disk FAIL",13,10,"$"
        INCLUDE "lib.inc"
