; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky
;
; Common routines for the CP/M-5801 utilities. Include in the code,
; after util.inc. Unless said otherwise they keep X, Y and U.

; PUTC: print A.
putc:   PSH     X
        PSH     Y
        PSH     U
        STA     YL
        bdos    C_WRITE
        POP     U
        POP     Y
        POP     X
        RTN

; CRLF: print a new line.
crlf:   LDI     A,#CR
        SJP     putc
        LDI     A,#LF
        BCH     putc

; BLANK: print a space.
blank:  LDI     A,#0x20
        BCH     putc

; PSTR: print the string at Y, ended by '$'. Y ends after the '$'.
pstr:   LDA     (Y)
        INC     Y
        CPI     A,#'$
        BZS     pstr1
        SJP     putc
        BCH     pstr
pstr1:  RTN

; PSTRZ: print the string at Y, ended by 0 (for text with a '$').
pstrz:  LDA     (Y)
        INC     Y
        CPI     A,#0
        BZS     pstr1
        SJP     putc
        BCH     pstrz

; PHEX: print A as two hex digits.
phex:   PSH     A
        SHR
        SHR
        SHR
        SHR
        SJP     pnib
        POP     A
pnib:   ANI     A,#0x0F
        CPI     A,#10
        BCS     pnib1
        REC
        ADI     A,#'0
        BCH     putc
pnib1:  REC
        ADI     A,#'A-10
        BCH     putc

; PDEC: print X in decimal, right aligned in 5 columns.
; PDECN: print X in decimal, with no padding. Both change X.
pdec:   LDI     A,#0x20
        BCH     pdec0
pdecn:  LDI     A,#0
pdec0:  STA     (pd_pad)
        PSH     Y
        PSH     U
        LDI     A,#0
        STA     (pd_on)         ; no digit printed yet
        LDI     YH,#>pd_pow
        LDI     YL,#<pd_pow
pd1:    LDA     (Y)             ; U = next power of ten
        STA     UH
        INC     Y
        LDA     (Y)
        STA     UL
        INC     Y
        LDI     A,#0
        STA     (pd_dig)
pd2:    LDA     XL              ; X - U, C set if no borrow
        SEC
        SBC     UL
        STA     (pd_lo)
        LDA     XH
        SBC     UH
        BCR     pd3
        STA     XH
        LDA     (pd_lo)
        STA     XL
        LDA     (pd_dig)
        INC     A
        STA     (pd_dig)
        BCH     pd2
pd3:    LDA     (pd_dig)
        BZR     pd4
        LDA     (pd_on)
        BZR     pd4
        LDA     UL              ; the last digit is always printed
        CPI     A,#1
        BZS     pd4
        LDA     (pd_pad)        ; a leading zero: pad or nothing
        BZS     pd5
        SJP     putc
        BCH     pd5
pd4:    LDI     A,#1
        STA     (pd_on)
        LDA     (pd_dig)
        REC
        ADI     A,#'0
        SJP     putc
pd5:    LDA     UL
        CPI     A,#1
        BZR     pd1
        POP     U
        POP     Y
        RTN

pd_pow: .dw     10000, 1000, 100, 10, 1
pd_pad: .ds     1
pd_on:  .ds     1
pd_dig: .ds     1
pd_lo:  .ds     1
