; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; SUBMIT: run the commands of a file, for CP/M-5801. A new LH5801
; program that works as the CP/M 2.2 SUBMIT:
;
;   SUBMIT NAME a b c       run NAME.SUB, with $1 = a, $2 = b, ...
;
; In the file, $1 to $9 are the parameters, $$ is a '$' and ^X is
; CTRL-X. SUBMIT writes the lines to A:$$$.SUB, the last one first, one
; per record (a length byte and the text), and starts a warm boot: the
; CCP then reads the commands from the file, the first one first.

        .title  submit
        .include "cpm.inc"
        .include "util.inc"

        .area   CODE (ABS)
        .org    0x0100

        .macro  pmsg m
        ld_y    m
        SJP     pstr
        .endm

        .macro  ldxm v
        LDA     (v)
        STA     XL
        LDA     (v+1)
        STA     XH
        .endm

        .macro  stxm v                  ; changes A
        LDA     XL
        STA     (v)
        LDA     XH
        STA     (v+1)
        .endm

start:  LDI     S,#stktop-1     ; SUBMIT ends with a warm boot
        ; the parameters: the words of the tail after the file name
        ld_x    BUFF
        LDA     (X)
        INC     X
        ADR     X               ; X = the end of the tail
        LDI     A,#0
        STA     (X)
        STA     (npar)
        ld_x    BUFF+1
        SJP     skipbl
        SJP     word            ; the file name
par1:   SJP     skipbl
        LDA     (X)
        BZS     par2
        LDA     (npar)
        CPI     A,#9
        BCR     par1a
        JMP     parerr
par1a:  SHL                     ; ppar[npar] = X
        PSH     X
        ld_x    ppar
        ADR     X
        LDA     XL
        STA     YL
        LDA     XH
        STA     YH
        POP     X
        LDA     XH
        STA     (Y)
        INC     Y
        LDA     XL
        STA     (Y)
        SJP     word            ; to the end of the word
        LDA     (X)
        BZS     par1b           ; the end of the tail
        LDI     A,#0            ; ended by a zero
        STA     (X)
        INC     X
par1b:
        LDA     (npar)
        INC     A
        STA     (npar)
        BCH     par1

par2:   ; open NAME.SUB
        LDI     A,#'S
        STA     (FCB+9)
        LDI     A,#'U
        STA     (FCB+10)
        LDI     A,#'B
        STA     (FCB+11)
        LDI     A,#0
        STA     (FCB+12)
        STA     (FCB+32)
        ld_y    FCB
        bdos    F_OPEN
        CPI     A,#0xFF
        BZR     rd0
        pmsg    m_nosub
        JMP     WBOOTV

rd0:    ; read it all into fbuf
        ld_x    fbuf
        stxm    fend
rd1:    ldxm    fend
        LDA     XH              ; room left? (below the CCP)
        CPI     A,#>CCP-1
        BCR     rd2
        pmsg    m_toobig
        JMP     WBOOTV
rd2:    LDA     XL
        STA     YL
        LDA     XH
        STA     YH
        bdos    F_DMAOFF
        ld_y    FCB
        bdos    F_READ
        CPI     A,#0
        BZR     rd3
        ldxm    fend
        LDI     A,#128
        ADR     X
        stxm    fend
        BCH     rd1
rd3:    ldxm    fend            ; a ^Z after the data
        LDI     A,#EOF
        STA     (X)
        INC     X
        stxm    recs            ; the records start here
        stxm    rp
        LDI     A,#0
        STA     (nrec)
        STA     (nrec+1)

        ; the lines, one record each
        ld_x    fbuf
        stxm    fp
line0:  SJP     newrec
line1:  ldxm    fp
        LDA     (X)
        INC     X
        PSH     A               ; stxm changes A
        stxm    fp
        POP     A
        CPI     A,#EOF
        BZS     line9
        CPI     A,#LF
        BZS     line1
        CPI     A,#CR
        BZS     line8
        CPI     A,#'$
        BZS     dollar
        CPI     A,#'^
        BZS     ctrl
        SJP     putch
        BCH     line1

dollar: ldxm    fp
        LDA     (X)
        INC     X
        PSH     A               ; stxm changes A
        stxm    fp
        POP     A
        CPI     A,#'$
        BZR     dol1
        SJP     putch           ; $$
        BCH     line1
dol1:   SEC                     ; $1 .. $9
        SBI     A,#'1
        CPI     A,#9
        BCR     dol2
        JMP     parerr
dol2:   CPA     (npar)          ; a missing parameter is empty
        BCS     line1
        SHL
        ld_x    ppar
        ADR     X
        LDA     (X)
        STA     YH
        INC     X
        LDA     (X)
        STA     YL
dol3:   LDA     (Y)
        BZS     line1
        INC     Y
        PSH     Y
        SJP     putch
        POP     Y
        BCH     dol3

ctrl:   ldxm    fp              ; ^X: CTRL-X
        LDA     (X)
        INC     X
        PSH     A               ; stxm changes A
        stxm    fp
        POP     A
        ANI     A,#0x1F
        SJP     putch
        BCH     line1

line8:  SJP     endrec          ; end of a line
        BCH     line0
line9:  SJP     endrec          ; end of the file

        ; write A:$$$.SUB, the last record first
        LDA     (nrec)
        BZR     wr0
        LDA     (nrec+1)
        BZR     wr0
        JMP     WBOOTV          ; nothing to do
wr0:    ld_y    subfcb
        bdos    F_DELETE
        ld_y    subfcb
        bdos    F_MAKE
        CPI     A,#0xFF
        BZR     wr1
        pmsg    m_nodir
        JMP     WBOOTV
wr1:    ldxm    rp              ; the last record
wr2:    LDA     XL
        SEC
        SBI     A,#128
        STA     XL
        LDA     XH
        SBI     A,#0
        STA     XH
        stxm    rp
        LDA     XL
        STA     YL
        LDA     XH
        STA     YH
        bdos    F_DMAOFF
        ld_y    subfcb
        bdos    F_WRITE
        CPI     A,#0
        BZS     wr3
        pmsg    m_wrerr
        JMP     WBOOTV
wr3:    ldxm    rp
        LDA     (recs)          ; back at the first record?
        CPA     XL
        BZR     wr2
        LDA     (recs+1)
        CPA     XH
        BZR     wr2
        ld_y    subfcb
        bdos    F_CLOSE
        CPI     A,#0xFF
        BZR     wr4
        pmsg    m_wrerr
wr4:    JMP     WBOOTV          ; the CCP finds $$$.SUB

;-------------------------------------------------------------------------

; NEWREC: start a record at rp: length 0, zeros.
newrec: ldxm    rp
        LDI     A,#0
        LDI     UL,#127
nr1:    STA     (X)
        INC     X
        LOP     .+2-nr1
        RTN

; PUTCH: add A to the record at rp.
putch:  STA     (ch)
        ldxm    rp
        LDA     (X)
        CPI     A,#125
        BCR     pc1
        pmsg    m_long
        JMP     WBOOTV
pc1:    INC     A
        STA     (X)
        ADR     X
        LDA     (ch)
        STA     (X)
        RTN

; ENDREC: keep the record at rp if it is not empty.
endrec: ldxm    rp
        LDA     (X)
        BZS     er1
        LDI     A,#128
        ADR     X
        stxm    rp
        LDA     (nrec)
        INC     A
        STA     (nrec)
        BZR     er1
        LDA     (nrec+1)
        INC     A
        STA     (nrec+1)
er1:    RTN

; WORD: move X to the end of the word (a blank or the zero).
word:   LDA     (X)
        BZS     wd1
        CPI     A,#0x20
        BZS     wd1
        INC     X
        BCH     word
wd1:    RTN

; SKIPBL: skip the blanks at X.
skipbl: LDA     (X)
        CPI     A,#0x20
        BZR     sb1
        INC     X
        BCH     skipbl
sb1:    RTN

parerr: pmsg    m_parerr
        JMP     WBOOTV

        .include "lib.inc"

m_nosub: .db    CR,LF
        .ascii  "No 'SUB' File Present$"
m_parerr: .db   CR,LF
        .ascii  "Parameter Error$"
m_long: .db     CR,LF
        .ascii  "Command Buffer Overflow$"
m_toobig: .db   CR,LF
        .ascii  "Submit File Too Large$"
m_nodir: .db    CR,LF
        .ascii  "Directory Full$"
m_wrerr: .db    CR,LF
        .ascii  "Disk Write Error$"

subfcb: .db     1               ; A:$$$.SUB
        .ascii  "$$$     SUB"
        .db     0,0,0,0,0,0,0,0,0,0,0,0
        .db     0,0,0,0,0,0,0,0,0,0,0,0

npar:   .ds     1
ch:     .ds     1
ppar:   .ds     18              ; the parameters, high byte first
fend:   .ds     2
fp:     .ds     2
rp:     .ds     2
recs:   .ds     2
nrec:   .ds     2

        .ds     64
stktop:

fbuf:                           ; the file, then the records
