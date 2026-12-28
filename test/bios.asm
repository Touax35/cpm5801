; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; Calls the BIOS entries through the jump table, as the BDOS will.
; Each check prints its name, then "ok" or "FAIL".

        .title  bios
        .include "io.inc"
        .include "cpm.inc"

CONST   =       BIOS+0x06
CONOUT  =       BIOS+0x0C
LIST    =       BIOS+0x0F
SELDSK  =       BIOS+0x1B
SETTRK  =       BIOS+0x1E
SETSEC  =       BIOS+0x21
SETDMA  =       BIOS+0x24
READ    =       BIOS+0x27
WRITE   =       BIOS+0x2A
SECTRAN =       BIOS+0x30

BUF1    =       0x0400
BUF2    =       0x0500
SAVE    =       0x0040

        .area   CODE (ABS)
        .org    0x0100

        LDI     S,#0xD7FF
        LDI     XH,#>m_conout   ; CONOUT, through the BIOS
        LDI     XL,#<m_conout
pr:     LIN     X
        BZS     pr1
        STA     UL
        SJP     CONOUT
        BCH     pr
pr1:
        LDI     XH,#>m_const    ; CONST with no key: 00H
        LDI     XL,#<m_const
        SJP     pstr
        SJP     CONST
        SJP     check0

        LDI     XH,#>m_sel      ; SELDSK 0 and 1: DPHs 16 bytes apart
        LDI     XL,#<m_sel
        SJP     pstr
        LDI     UL,#0
        SJP     SELDSK
        LDA     XL
        STA     (SAVE)
        LDA     XH
        BZS     fail
        LDI     UL,#1
        SJP     SELDSK
        LDA     XL
        SEC
        SBC     (SAVE)
        CPI     A,#16
        SJP     checkz

        LDI     XH,#>m_nosel    ; SELDSK 4: 0000H
        LDI     XL,#<m_nosel
        SJP     pstr
        LDI     UL,#4
        SJP     SELDSK
        LDA     XH
        BZR     fail
        LDA     XL
        SJP     check0

        LDI     XH,#>m_xlt      ; SECTRAN 1 with the skew table of A: = 7
        LDI     XL,#<m_xlt
        SJP     pstr
        LDI     UL,#0
        SJP     SELDSK
        LIN     X               ; XLT, low byte first
        STA     YL
        LDA     (X)
        STA     YH
        LDI     UH,#0
        LDI     UL,#1
        SJP     SECTRAN
        LDA     XL
        CPI     A,#7
        SJP     checkz

        LDI     XH,#>m_noxlt    ; SECTRAN 5 with no table = 6
        LDI     XL,#<m_noxlt
        SJP     pstr
        LDI     YH,#0
        LDI     YL,#0
        LDI     UH,#0
        LDI     UL,#5
        SJP     SECTRAN
        LDA     XL
        CPI     A,#6
        SJP     checkz

        LDI     XH,#>m_rw       ; B: track 10 sector 3: write, read back
        LDI     XL,#<m_rw
        SJP     pstr
        LDI     XH,#>BUF1
        LDI     XL,#<BUF1
        LDI     A,#0x55
        LDI     UL,#127
fill:   SIN     X
        INC     A
        LOP     .+2-fill
        LDI     UL,#1
        SJP     SELDSK
        LDI     UH,#0
        LDI     UL,#10
        SJP     SETTRK
        LDI     UL,#3
        SJP     SETSEC
        LDI     UH,#>BUF1
        LDI     UL,#<BUF1
        SJP     SETDMA
        LDI     UL,#0
        SJP     WRITE
        CPI     A,#0
        BZR     fail
        LDI     UH,#>BUF2
        LDI     UL,#<BUF2
        SJP     SETDMA
        SJP     READ
        CPI     A,#0
        BZR     fail
        LDI     XH,#>BUF1
        LDI     XL,#<BUF1
        LDI     YH,#>BUF2
        LDI     YL,#<BUF2
        LDI     UL,#127
cmp:    LIN     X
        CPA     (Y)
        BZR     fail
        INC     Y
        LOP     .+2-cmp
        LDI     A,#0
        SJP     check0

        LDI     XH,#>m_bad      ; sector 27 does not exist: READ = 1
        LDI     XL,#<m_bad
        SJP     pstr
        LDI     UH,#0
        LDI     UL,#27
        SJP     SETSEC
        SJP     READ
        CPI     A,#1
        SJP     checkz

        LDI     UL,#'P          ; LIST: printer.txt gets "P"
        SJP     LIST

        LDI     XH,#>m_end
        LDI     XL,#<m_end
        SJP     pstr
        LDI     A,#0
        SJP     exit

; CHECK0: "ok" if A = 0, else fail. CHECKZ: "ok" if Z is set.
check0: CPI     A,#0
checkz: BZR     fail
        LDI     XH,#>m_ok
        LDI     XL,#<m_ok
        SJP     pstr
        RTN

fail:   LDI     XH,#>m_fail
        LDI     XL,#<m_fail
        SJP     pstr
        LDI     A,#1
        SJP     exit

m_conout: .ascii "CONOUT ok"
        .db     13,10,0
m_const: .ascii "CONST $"
m_sel:  .ascii  "SELDSK A: B: $"
m_nosel: .ascii "SELDSK E: $"
m_xlt:  .ascii  "SECTRAN skew $"
m_noxlt: .ascii "SECTRAN no table $"
m_rw:   .ascii  "WRITE READ B: $"
m_bad:  .ascii  "READ bad sector $"
m_ok:   .ascii  "ok"
        .db     13,10
        .ascii  "$"
m_fail: .ascii  "FAIL"
        .db     13,10
        .ascii  "$"
m_end:  .ascii  "BIOS OK"
        .db     13,10
        .ascii  "$"
        .include "lib.inc"
