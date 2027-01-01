; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; Console input of the nano board BIOS: the PC-1500 keyboard and the
; serial line (CON_STAT, CON_DATA).
;
; The keyboard is scanned as on the PC-1500: the LH5810 at F000H (ME1)
; drives one column line of PA low, the CPU reads the rows with ITA, a 0
; is a pressed key. ON is on PB7. A key is taken when it is first seen.
; There is no debounce: the key bits of the bridge do not bounce.
;
; SHIFT and DEF are prefix keys: they act on the next key. DEF is CTRL.
; With DEF, ( ) - and SPACE give [ ] _ and ESC. SML changes the case of
; the letters. CL gives Ctrl-X, MODE gives ESC, ON gives Ctrl-C.

KDDA    =       0xF00C
KOPA    =       0xF00E
KOPB    =       0xF00F

; Codes of the keys that are not characters
KSHIFT  =       0x80
KDEF    =       0x81
KSML    =       0x82

kbinit: LDI     A,#0
        STA     #(KOPA)
        STA     #(KDDA)
        STA     (kshift)
        STA     (kdef)
        STA     (ksml)
        STA     (kpend)
        LDI     A,#0xFF
        STA     (kprev)
        RTN

; CONST: A = FFH if a key is ready, else 00H.
const:  LDA     (kpend)
        BZR     cons1
        LDA     #(CON_STAT)
        ANI     A,#CON_RX_READY
        BZR     cons1
        SJP     kbscan
        CPI     A,#0
        BZS     cons2
        STA     (kpend)
cons1:  LDI     A,#0xFF
cons2:  RTN

; CONIN: wait for a key, A = the key, 7 bits.
conin:  LDA     (kpend)
        BZS     coni1
        STA     UL
        LDI     A,#0
        STA     (kpend)
        LDA     UL
        RTN
coni1:  LDA     #(CON_STAT)
        ANI     A,#CON_RX_READY
        BZS     coni2
        LDA     #(CON_DATA)
        ANI     A,#0x7F
        RTN
coni2:  SJP     kbscan
        CPI     A,#0
        BZS     conin
        RTN

; kbscan: A = the character of a newly pressed key, else 00H.
; Uses A, X, U.
kbscan: LDA     #(KOPB)                 ; ON
        ANI     A,#0x80
        BZS     kbs1
        LDI     UH,#64
        BCH     kbs5
kbs1:   LDI     UL,#0xFF                ; all columns: any key?
        SJP     kbrow
        BZR     kbs2
        LDI     A,#0xFF                 ; no key
        STA     (kprev)
        BCH     kbnone
kbs2:   LDI     UH,#0                   ; UH: code = column * 8 + row
        LDI     UL,#0x01                ; UL: the column line
kbs3:   SJP     kbrow
        BZR     kbs4
        LDA     UH
        REC
        ADI     A,#8
        STA     UH
        LDA     UL
        SHL
        STA     UL
        CPI     A,#0
        BZR     kbs3
        BCH     kbnone                  ; released meanwhile
kbs4:   SHR                             ; A: the rows; count the zeros below
        BCS     kbs5
        INC     UH
        BCH     kbs4
kbs5:   LDA     UH
        STA     UL
        LDA     (kprev)
        CPA     UL
        BZS     kbnone                  ; still down
        LDA     UL
        STA     (kprev)
        LDI     XH,#>kmap
        LDI     XL,#<kmap
        ADR     X
        LDA     (kshift)
        BZS     kbs6
        LDI     A,#65                   ; the shifted table follows
        ADR     X
kbs6:   LDA     (X)
        CPI     A,#0
        BZS     kbnone
        CPI     A,#KSHIFT
        BZR     kbs7
        LDA     (kshift)
        EAI     #0x01
        STA     (kshift)
        BCH     kbnone
kbs7:   CPI     A,#KDEF
        BZR     kbs8
        LDI     A,#1
        STA     (kdef)
        BCH     kbnone
kbs8:   CPI     A,#KSML
        BZR     kbs9
        LDA     (ksml)
        EAI     #0x20
        STA     (ksml)
        BCH     kbnone
kbs9:   STA     UL
        LDI     A,#0
        STA     (kshift)
        LDA     (kdef)
        BZR     kbctl
        LDA     UL                      ; SML: letters in lower case
        CPI     A,#'A
        BCR     kbs10
        CPI     A,#'Z+1
        BCS     kbs10
        ORA     (ksml)
        RTN
kbs10:  LDA     UL
        RTN
kbctl:  LDI     A,#0
        STA     (kdef)
        LDA     UL
        CPI     A,#'@
        BCR     kbc1
        CPI     A,#'Z+1
        BCS     kbc1
        ANI     A,#0x1F
        RTN
kbc1:   CPI     A,#0x28
        BZR     kbc2
        LDI     A,#'[
        RTN
kbc2:   CPI     A,#0x29
        BZR     kbc3
        LDI     A,#']
        RTN
kbc3:   CPI     A,#'-
        BZR     kbc4
        LDI     A,#'_
        RTN
kbc4:   CPI     A,#0x20
        BZR     kbc5
        LDI     A,#0x1B
        RTN
kbc5:   LDA     UL
        RTN
kbnone: LDI     A,#0
        RTN

; Drive the column lines of UL and read the rows into A. Z set: no key.
kbrow:  LDA     UL
        STA     #(KDDA)
        ITA
        EAI     #0xFF
        STA     XL
        LDI     A,#0
        STA     #(KDDA)
        LDA     XL
        CPI     A,#0
        RTN

; The keys by code (column * 8 + row, as nano1500/host/keymap.json), then ON.
; 00H: no character. The shifted table has, on the F keys, ! " # $ % &.
kmap:
        .db     0x32,0x35,0x38,0x48,KSHIFT,0x59,0x4E,0x0B ; column 0
        .db     0x2E,0x2D,0x00,0x53,0x00,0x57,0x58,0x00 ; column 1
        .db     0x31,0x34,0x37,0x4A,0x00,0x55,0x4D,0x30 ; column 2
        .db     0x29,0x4C,0x4F,0x4B,0x00,0x49,0x28,0x0D ; column 3
        .db     0x2B,0x2A,0x2F,0x44,0x00,0x45,0x43,0x00 ; column 4
        .db     0x3D,0x08,0x50,0x46,0x00,0x52,0x56,0x20 ; column 5
        .db     0x09,0x1B,0x18,0x41,KDEF,0x51,0x5A,KSML ; column 6
        .db     0x33,0x36,0x39,0x47,0x00,0x54,0x42,0x0A ; column 7
        .db     0x03                    ; ON
; with SHIFT
        .db     0x32,0x35,0x38,0x48,KSHIFT,0x59,0x4E,0x0B ; column 0
        .db     0x2E,0x2C,0x00,0x53,0x21,0x57,0x58,0x00 ; column 1
        .db     0x31,0x34,0x37,0x4A,0x25,0x55,0x4D,0x30 ; column 2
        .db     0x3E,0x4C,0x4F,0x4B,0x26,0x49,0x3C,0x0D ; column 3
        .db     0x3B,0x3A,0x3F,0x44,0x22,0x45,0x43,0x00 ; column 4
        .db     0x40,0x7F,0x50,0x46,0x23,0x52,0x56,0x5E ; column 5
        .db     0x09,0x1B,0x18,0x41,KDEF,0x51,0x5A,KSML ; column 6
        .db     0x33,0x36,0x39,0x47,0x24,0x54,0x42,0x0A ; column 7
        .db     0x03
