; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; The screen driver of the nano board (os/nano_vid.inc) on the plain ME1
; RAM of the emulator. Prints text with VIDOUT, then shows the screen: for
; each row the 80 characters, a bar and the color bytes of the first 10
; cells. The last line has the variables VROW to VLINE.

        .title  nanovid
        .include "io.inc"
        .area   CODE (ABS)
        .org    0x0100

        LDI     S,#0x7FFF
        SJP     VIDINIT
        LDI     YH,#'A                  ; 45 numbered lines: the ring wraps
lines:  LDA     YH
        STA     UL
        LDI     YL,#78
line1:  SJP     VIDOUT
        DEC     YL
        BZR     line1
        LDI     UL,#13
        SJP     VIDOUT
        LDI     UL,#10
        SJP     VIDOUT
        INC     YH
        CPI     YH,#'A+45
        BZR     lines
        LDI     XH,#>script
        LDI     XL,#<script
say:    LIN     X
        CPI     A,#0xFF
        BZS     show
        STA     UL
        SJP     VIDOUT
        BCH     say

script: .db     0x1B,'=,0x20,0x20       ; ESC =: row 0, column 0
        .ascii  "HOME"
        .db     8,8,'X,9,'T,11,'U,12,'R ; BS, TAB, up in row 0, right
        .db     0x1B,'=,0x22,0x20,0x1B,'b,'4,0x1B,'c,'1
        .ascii  "RED ON BLUE"
        .db     0x1B,'b,'0,0x1B,'c,'0
        .db     13,10,0xD2,0xC5,0xD6    ; REV in reverse
        .db     0x1B,'=,0x25,0x25,0x18  ; row 5, column 5: erase the line
        .db     0x1B,'=,0x24,0x20+79,'W,'w ; the last column goes on to row 5
        .db     0x1B,'=,0x36,0x22,0x17  ; row 22, column 2: erase the rest
        .db     0x1B,'=,0x7F,0x23,'c    ; no such row: stays in row 22
        .db     7,0x7F,0x1B,'x,'e       ; ignored codes, unknown ESC
        .db     0x1E,0x0B,'H            ; home, up does nothing
        .db     0x1B,'=,0x38,0x20+79,'!, 0xFF   ; last cell: scroll

show:   LDA     #(VSTART)
        STA     XH
        LDA     #(VSTART+1)
        STA     XL
        LDI     YH,#VROWS
row:    LDI     UL,#VCOLS-1
text:   SJP     ring
        LDA     #(X)
        SJP     putc
        INC     X
        LOP     .+2-text
        LDI     A,#'|
        SJP     putc
        LDI     A,#256-VCOLS            ; back to the start of the row
        ADR     X
        DEC     XH
        LDI     UL,#9
color:  SJP     ring
        LDA     XH
        EAI     #0x10
        STA     XH
        LDA     #(X)
        SJP     hex
        INC     X
        LOP     .+2-color
        LDI     A,#VCOLS-10
        ADR     X
        SJP     crlf
        DEC     YH
        BZR     row
        LDI     XH,#>VROW
        LDI     XL,#<VROW
        LDI     UL,#5
vars:   LDA     #(X)
        SJP     hex
        LDI     A,#0x20
        SJP     putc
        INC     X
        LOP     .+2-vars
        SJP     crlf
        LDI     A,#0
        JMP     exit

; X in the video RAM.
ring:   LDA     XH
        ANI     A,#0x07
        ORI     A,#0x70
        STA     XH
        RTN

crlf:   LDI     A,#13
        SJP     putc
        LDI     A,#10
        JMP     putc

; Print A in hex.
hex:    PSH     A
        AEX
        SJP     hex1
        POP     A
hex1:   ANI     A,#0x0F
        CPI     A,#10
        BCR     hex2
        REC
        ADI     A,#7
hex2:   REC
        ADI     A,#'0
        JMP     putc

        .include "nano_vid.inc"
        .include "lib.inc"
