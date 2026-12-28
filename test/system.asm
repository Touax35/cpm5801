; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; SYSTEM.COM, run by the CCP in the system test (see system.in): print
; the command tail and the two FCBs that the CCP filled in. Return to
; the CCP with RTN, or with a warm boot (JMP 0000H) when the first
; argument is BOOT.

        .title  system
        .include "cpm.inc"

FCB1    =       0x005C
FCB2    =       0x006C

        .area   CODE (ABS)
        .org    0x0100

        .macro  bdos fn
        LDI     UL,#fn
        SJP     BDOSV
        .endm

        .macro  pmsg m
        LDI     YH,#>m
        LDI     YL,#<m
        bdos    9
        .endm

        pmsg    m_tail
        LDA     (TBUFF)         ; tail length
        STA     UH
        LDI     XH,#>(TBUFF+1)
        LDI     XL,#<(TBUFF+1)
tail1:  LDA     UH
        BZS     tail2
        LIN     X
        SJP     putc
        DEC     UH
        BCH     tail1
tail2:  pmsg    m_fcb1
        LDI     XH,#>FCB1
        LDI     XL,#<FCB1
        SJP     pfcb
        pmsg    m_fcb2
        LDI     XH,#>FCB2
        LDI     XL,#<FCB2
        SJP     pfcb
        pmsg    m_end
        ; BOOT: leave with a warm boot
        LDI     XH,#>(FCB1+1)
        LDI     XL,#<(FCB1+1)
        LDI     YH,#>boot
        LDI     YL,#<boot
        LDI     UH,#4
cmp1:   LIN     X
        CPA     (Y)
        BZR     back
        INC     Y
        DEC     UH
        BZR     cmp1
        JMP     WBOOTV
back:   RTN

; PFCB: print the FCB at X as d:NNNNNNNN.TTT
pfcb:   LIN     X
        REC
        ADI     A,#'0
        SJP     putc
        LDI     A,#':
        SJP     putc
        LDI     UH,#8
pf1:    LIN     X
        SJP     putc
        DEC     UH
        BZR     pf1
        LDI     A,#'.
        SJP     putc
        LDI     UH,#3
pf2:    LIN     X
        SJP     putc
        DEC     UH
        BZR     pf2
        RTN

; PUTC: print A, keep X and U.
putc:   PSH     X
        PSH     U
        STA     YL
        bdos    2
        POP     U
        POP     X
        RTN

m_tail: .ascii  "tail=[$"
m_fcb1: .ascii  "]\r\nfcb1=$"
m_fcb2: .ascii  " fcb2=$"
m_end:  .ascii  "\r\n$"
boot:   .ascii  "BOOT"
