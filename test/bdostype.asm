; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; TYPE B:HELLO.TXT, a file that cpmtools put there (see bdostype.pre).

        .title  bdostype
        .include "io.inc"
        .include "cpm.inc"

        .area   CODE (ABS)
        .org    0x0100

        .macro  bdos fn
        LDI     UL,#fn
        SJP     BDOSV
        .endm

        LDI     YH,#>fcb
        LDI     YL,#<fcb
        bdos    15              ; open
        CPI     A,#0xFF
        BZS     fail
next:   LDI     YH,#>fcb
        LDI     YL,#<fcb
        bdos    20              ; read the next record into 0080H
        BZR     done
        LDI     XH,#0
        LDI     XL,#TBUFF
type1:  LDA     (X)
        CPI     A,#0x1A         ; ^Z: end of text
        BZS     done
        PSH     X
        STA     YL
        bdos    2
        POP     X
        INC     XL
        BZR     type1           ; until the end of 0080H-00FFH
        BCH     next

done:   LDI     A,#0
        STA     #(EMU_EXIT)
fail:   LDI     A,#1
        STA     #(EMU_EXIT)

fcb:    .db     2               ; B:
        .ascii  "HELLO   TXT"
        .ds     24
