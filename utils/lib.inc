; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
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

; PDEC24: print the 24-bit value at pd_v (low byte first) in decimal,
; right aligned in 5 columns at least. Changes pd_v.
pdec24: PSH     X
        PSH     Y
        PSH     U
        LDI     A,#0
        STA     (pd_on)
        LDI     A,#8            ; digits left
        STA     (pd_n)
        LDI     YH,#>pd_p24
        LDI     YL,#<pd_p24
p24a:   LDI     A,#0
        STA     (pd_dig)
p24b:   LDA     (pd_v)          ; pd_v - power, C set if no borrow
        SEC
        SBC     (Y)
        STA     (pd_t)
        INC     Y
        LDA     (pd_v+1)
        SBC     (Y)
        STA     (pd_t+1)
        INC     Y
        LDA     (pd_v+2)
        SBC     (Y)
        DEC     Y
        DEC     Y
        BCR     p24c
        STA     (pd_v+2)
        LDA     (pd_t+1)
        STA     (pd_v+1)
        LDA     (pd_t)
        STA     (pd_v)
        LDA     (pd_dig)
        INC     A
        STA     (pd_dig)
        BCH     p24b
p24c:   LDA     (pd_dig)
        BZR     p24d
        LDA     (pd_on)
        BZR     p24d
        LDA     (pd_n)          ; the last digit always
        CPI     A,#1
        BZS     p24d
        CPI     A,#6            ; a leading zero: blank in the last 5
        BCS     p24e
        LDI     A,#0x20
        SJP     putc
        BCH     p24e
p24d:   LDI     A,#1
        STA     (pd_on)
        LDA     (pd_dig)
        REC
        ADI     A,#'0
        SJP     putc
p24e:   LDA     (pd_n)
        DEC     A
        STA     (pd_n)
        BZS     p24f
        INC     Y
        INC     Y
        INC     Y
        BCH     p24a
p24f:   POP     U
        POP     Y
        POP     X
        RTN

; powers of ten, 3 bytes, low byte first
pd_p24: .db     0x80,0x96,0x98  ; 10000000
        .db     0x40,0x42,0x0F  ; 1000000
        .db     0xA0,0x86,0x01  ; 100000
        .db     0x10,0x27,0x00  ; 10000
        .db     0xE8,0x03,0x00  ; 1000
        .db     0x64,0x00,0x00  ; 100
        .db     0x0A,0x00,0x00  ; 10
        .db     0x01,0x00,0x00  ; 1
pd_v:   .ds     3
pd_t:   .ds     2
pd_n:   .ds     1
