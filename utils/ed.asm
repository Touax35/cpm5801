; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; ED: the line editor, for CP/M-5801. A new LH5801 program with the
; main commands of the CP/M 2.2 ED. "ED NAME.TYP" edits the file in a
; buffer in memory; E writes the buffer and the rest of the file to
; NAME.$$$, which becomes NAME.TYP, the old file becoming NAME.BAK.
;
; Commands (n is a number, # is 65535, -n goes back; n is 1 if left
; out). Several commands may follow each other on a line.
;   nA      append n lines of the file to the buffer (#A: all of it)
;   nW      write n lines from the top of the buffer to the new file
;   B  -B   move to the top / the end of the buffer
;   nC      move n characters             nD   delete n characters
;   nL      move n lines (0L: line start) nK   kill n lines
;   nT      type n lines (0T: line start to the pointer)
;   nP      type n pages of 23 lines from the pointer, and move there
;   I       insert lines, until CTRL-Z; "Itext^Z" inserts text
;   nFtext  find text n times (the text ends at CTRL-Z or at the end
;           of the line)
;   nSold^Znew   substitute new for old, n times
;   E       end: save and quit       H   save and go on editing
;   Q       quit without saving (asks)
; An error stops the line: BREAK "x" AT c, with x = '#' (not found),
; '>' (buffer full) or '?' (unknown command).

        .title  ed
        .include "cpm.inc"
        .include "util.inc"

        .area   CODE (ABS)
        .org    0x0100

        .macro  jz      l
        BZR     .+5
        JMP     l
        .endm
        .macro  jnz     l
        BZS     .+5
        JMP     l
        .endm
        .macro  jcr     l               ; jump if C is clear
        BCS     .+5
        JMP     l
        .endm

        .macro  pmsg m
        ld_y    m
        SJP     pstr
        .endm

        .macro  ldxm v                  ; X = (v), changes A
        LDA     (v)
        STA     XL
        LDA     (v+1)
        STA     XH
        .endm
        .macro  stxm v                  ; (v) = X, changes A
        LDA     XL
        STA     (v)
        LDA     XH
        STA     (v+1)
        .endm
        .macro  ldym v                  ; Y = (v), changes A
        LDA     (v)
        STA     YL
        LDA     (v+1)
        STA     YH
        .endm
        .macro  stym v                  ; (v) = Y, changes A
        LDA     YL
        STA     (v)
        LDA     YH
        STA     (v+1)
        .endm
        .macro  ldum v                  ; U = (v), changes A
        LDA     (v)
        STA     UL
        LDA     (v+1)
        STA     UH
        .endm

CTLZ    =       0x1A
PAGE    =       23

start:  LDI     S,#stktop-1     ; ED ends with a warm boot
        ; keep the file name: the FCB is in the default buffer area
        ld_x    FCB
        ld_y    ofcb
        LDI     UL,#15
st1:    LDA     (X)
        STA     (Y)
        INC     X
        INC     Y
        LOP     .+2-st1
        LDA     (ofcb+1)
        CPI     A,#0x20
        BZR     init
        pmsg    m_noname
        JMP     WBOOTV

init:   ; the buffer: from bufb up to 256 bytes below the BDOS
        ld_x    bufbeg
        stxm    bufb
        stxm    bufe
        stxm    cpp
        LDA     (BDOSV+1)       ; JMP BDOSE: high byte first
        DEC     A
        STA     (bmax+1)
        LDI     A,#0
        STA     (bmax)
        STA     (optr)
        STA     (srceof)
        LDI     A,#128
        STA     (sptr)
        ; the source: ofcb
        ld_x    ofcb
        ld_y    sfcb
        SJP     cpfcb
        ld_y    sfcb
        bdos    F_OPEN
        CPI     A,#0xFF
        BZR     init1
        LDI     A,#1
        STA     (srceof)
        pmsg    m_new
init1:  ; the new file: NAME.$$$
        ld_x    ofcb
        ld_y    tfcb
        SJP     cpfcb
        LDI     A,#'$
        STA     (tfcb+9)
        STA     (tfcb+10)
        STA     (tfcb+11)
        ld_y    tfcb
        bdos    F_DELETE
        ld_y    tfcb
        bdos    F_MAKE
        CPI     A,#0xFF
        BZR     cmdloop
        pmsg    m_nodir
        JMP     WBOOTV

;-------------------------------------------------------------------------
; The command loop

cmdloop:
        LDI     S,#stktop-1
        SJP     crlf
        LDI     A,#'*
        SJP     putc
        LDI     A,#126
        STA     (lbuf)
        ld_y    lbuf
        bdos    C_READSTR
        SJP     crlf
        ld_x    lbuf+1          ; zero at the end of the line
        LDA     (X)
        INC     X
        ADR     X
        LDI     A,#0
        STA     (X)
        ld_x    lbuf+2
        stxm    lp
        ; one command
cmd:    ldxm    lp
cmd0:   LDA     (X)
        BZS     cmdloop
        CPI     A,#0x20
        BZR     cmd1
        INC     X
        BCH     cmd0
cmd1:   ; the number
        LDI     A,#0
        STA     (neg)
        LDI     A,#1
        STA     (num)
        LDI     A,#0
        STA     (num+1)
        STA     (hasnum)
        LDA     (X)
        CPI     A,#'-
        BZR     cmd2
        LDI     A,#1
        STA     (neg)
        INC     X
        LDA     (X)
cmd2:   CPI     A,#'#
        BZR     cmd3
        LDI     A,#0xFF
        STA     (num)
        STA     (num+1)
        STA     (hasnum)
        INC     X
        BCH     cmd5
cmd3:   SJP     isdigit
        BCR     cmd5
        LDI     A,#1
        STA     (hasnum)
        LDI     A,#0
        STA     (num)
        STA     (num+1)
cmd4:   LDA     (X)
        SJP     isdigit
        BCR     cmd5
        SEC
        SBI     A,#'0
        SJP     num10           ; num = num*10 + A
        INC     X
        BCH     cmd4
cmd5:   LDA     (X)             ; the command letter
        INC     X
        PSH     A
        stxm    lp
        POP     A
        STA     (cmdch)
        ANI     A,#0x5F         ; upper case
        CPI     A,#'A
        jz      c_a
        CPI     A,#'B
        jz      c_b
        CPI     A,#'C
        jz      c_c
        CPI     A,#'D
        jz      c_d
        CPI     A,#'E
        jz      c_e
        CPI     A,#'F
        jz      c_f
        CPI     A,#'H
        jz      c_h
        CPI     A,#'I
        jz      c_i
        CPI     A,#'K
        jz      c_k
        CPI     A,#'L
        jz      c_l
        CPI     A,#'P
        jz      c_p
        CPI     A,#'Q
        jz      c_q
        CPI     A,#'S
        jz      c_s
        CPI     A,#'T
        jz      c_t
        CPI     A,#'W
        jz      c_w
        LDI     A,#'?
        JMP     brk

; ISDIGIT: C set if A is '0'..'9'. Keeps A.
isdigit:
        CPI     A,#'0
        BCR     isd1
        CPI     A,#'9+1
        BCS     isd0
        SEC
        RTN
isd0:   REC
isd1:   RTN

; NUM10: num = num*10 + A
num10:  STA     (tmp)
        ldym    num             ; Y = num
        LDA     YL              ; num*2
        SHL
        STA     YL
        LDA     YH
        ROL
        STA     YH
        stym    tmp2            ; tmp2 = num*2
        LDA     YL              ; num*8
        SHL
        STA     YL
        LDA     YH
        ROL
        STA     YH
        LDA     YL
        SHL
        STA     YL
        LDA     YH
        ROL
        STA     YH
        LDA     YL              ; num*8 + num*2 + A
        REC
        ADC     (tmp2)
        STA     YL
        LDA     YH
        ADC     (tmp2+1)
        STA     YH
        LDA     YL
        REC
        ADC     (tmp)
        STA     (num)
        LDA     YH
        ADI     A,#0
        STA     (num+1)
        RTN

; BRK: BREAK "A" AT c, then the next line of commands.
brk:    STA     (tmp)
        pmsg    m_brk1
        LDA     (tmp)
        SJP     putc
        pmsg    m_brk2
        LDA     (cmdch)
        SJP     putc
        JMP     cmdloop

; NEXTN: count down num; C set while there are more times to do.
nextn:  LDA     (num)
        BZR     nx1
        LDA     (num+1)
        BZS     nx2
        DEC     A
        STA     (num+1)
nx1:    LDA     (num)
        DEC     A
        STA     (num)
        SEC
        RTN
nx2:    REC
        RTN

;-------------------------------------------------------------------------
; Pointer commands

c_b:    ldxm    bufb            ; B: top, -B: end
        LDA     (neg)
        BZS     cb1
        ldxm    bufe
cb1:    stxm    cpp
        JMP     cmd

c_c:    SJP     c_c1x           ; nC
        stxm    cpp
        JMP     cmd

c_d:    ; nD: delete n characters, after or before the pointer
        ldxm    cpp
        stxm    from
        SJP     c_c1x           ; X = cpp moved n characters
        LDA     (neg)
        BZS     cd1
        stxm    from            ; back: from X to the pointer
        ldxm    cpp
cd1:    stxm    to
        SJP     delrange
        JMP     cmd

; C_C1X: X = the pointer moved num characters (num is used up).
c_c1x:  ldxm    cpp
ccx1:   SJP     nextn
        BCR     ccx9
        LDA     (neg)
        BZR     ccx2
        ldym    bufe
        SJP     cmpxy
        BZS     ccx9
        INC     X
        BCH     ccx1
ccx2:   ldym    bufb
        SJP     cmpxy
        BZS     ccx9
        DEC     X
        BCH     ccx1
ccx9:   RTN

; LINES: (from) and (to), the range of nL, nK, nT:
;   n > 0: from the pointer to past the nth line end
;   n = 0: from the start of the line to the pointer
;   -n:    from the start of the nth line back to the pointer
lines:  SJP     iszero
        BZR     ln1
        ; 0: line start .. pointer
        ldxm    cpp
        stxm    to
        SJP     lstart
        stxm    from
        RTN
ln1:    LDA     (neg)
        BZR     ln3
        ldxm    cpp             ; forward
        stxm    from
ln2:    SJP     nextn
        BCR     ln2a
        SJP     nextline
        BCH     ln2
ln2a:   stxm    to
        RTN
ln3:    ldxm    cpp             ; back
        stxm    to
        SJP     lstart
ln4:    SJP     nextn
        BCR     ln4a
        SJP     prevline
        BCH     ln4
ln4a:   stxm    from
        RTN

c_l:    SJP     iszero          ; 0L: the start of the line
        BZR     cl0
        ldxm    cpp
        SJP     lstart
        stxm    cpp
        JMP     cmd
cl0:    SJP     lines
        LDA     (neg)
        BZR     cl1
        ldxm    to
        stxm    cpp
        JMP     cmd
cl1:    ldxm    from
        stxm    cpp
        JMP     cmd

; ISZERO: Z set if the number of the command is 0.
iszero: LDA     (hasnum)
        BZS     iz1
        LDA     (num)
        BZR     iz2
        LDA     (num+1)
        RTN
iz1:    LDI     A,#1
        CPI     A,#0
iz2:    RTN

c_t:    SJP     lines
        SJP     typerange
        JMP     cmd

c_k:    SJP     lines
        SJP     delrange
        JMP     cmd

c_p:    ; nP: type n pages from the pointer, moving to each one
        SJP     iszero
        BZR     cp1
        LDI     A,#1            ; 0P: the page at the pointer
        STA     (num)
        LDI     A,#0
        STA     (stay)
        BCH     cp2
cp1:    LDI     A,#1
        STA     (stay)
cp2:    SJP     nextn
        jcr     cmd
        ldum    num
        PSH     U
        LDI     A,#PAGE
        STA     (num)
        LDI     A,#0
        STA     (num+1)
        STA     (neg)
        LDI     A,#1
        STA     (hasnum)
        LDA     (stay)          ; nP moves first, 0P does not
        BZS     cp3
        ldxm    cpp
        LDI     A,#PAGE
        STA     (cnt)
cp2a:   SJP     nextline
        LDA     (cnt)
        DEC     A
        STA     (cnt)
        BZR     cp2a
        stxm    cpp
cp3:    ldxm    cpp
        stxm    from
        LDI     A,#PAGE
        STA     (cnt)
cp3a:   SJP     nextline
        LDA     (cnt)
        DEC     A
        STA     (cnt)
        BZR     cp3a
        stxm    to
        SJP     typerange
        POP     U
        LDA     UL
        STA     (num)
        LDA     UH
        STA     (num+1)
        BCH     cp2

;-------------------------------------------------------------------------
; Text commands

; GETTEXT: X = the text at lp, U = its length; it ends at CTRL-Z or
; at the end of the line. lp moves past it (and the CTRL-Z). C set if
; it ended at CTRL-Z.
gettext:
        ldxm    lp
        PSH     X
        LDI     UH,#0
        LDI     UL,#0
gt1:    LDA     (X)
        BZS     gt2
        CPI     A,#CTLZ
        BZS     gt3
        INC     X
        INC     U
        BCH     gt1
gt2:    stxm    lp              ; at the end of the line
        POP     X
        REC
        RTN
gt3:    INC     X
        stxm    lp
        POP     X
        SEC
        RTN

c_i:    ; Itext^Z, Itext<end> (then insert mode), I<end>: insert mode
        SJP     gettext
        BCS     ciz
        LDA     UL
        BZR     ci1
        LDA     UH
        BZS     ci4             ; "I": insert mode
ci1:    SJP     insert          ; the text, a CR LF, insert mode
        ld_x    crlfs
        LDI     UH,#0
        LDI     UL,#2
        SJP     insert
        BCH     ci4
ciz:    LDA     UL              ; text^Z
        BZR     ciz1
        LDA     UH
        BZS     ci9
ciz1:   SJP     insert
ci9:    JMP     cmd
ci4:    LDI     A,#126          ; the next line
        STA     (lbuf)
        ld_y    lbuf
        bdos    C_READSTR
        LDI     A,#LF
        SJP     putc
        ld_x    lbuf+2
        LDI     UH,#0
        LDI     UL,#0
ci5:    LDA     (lbuf+1)        ; up to the end or a ^Z
        CPA     UL
        BZS     ci6
        LDA     (X)
        CPI     A,#CTLZ
        BZS     ci7
        INC     X
        INC     U
        BCH     ci5
ci6:    ld_x    lbuf+2          ; the whole line, and CR LF
        SJP     insert
        ld_x    crlfs
        LDI     UH,#0
        LDI     UL,#2
        SJP     insert
        BCH     ci4
ci7:    ld_x    lbuf+2          ; up to the ^Z, and the end
        SJP     insert
        JMP     cmdloop         ; the rest of the line is dropped

c_f:    ; nFtext
        SJP     gettext
        SJP     settarget
cf1:    SJP     nextn
        jcr     cmd
        SJP     find
        BCS     cf1
        LDI     A,#'#
        JMP     brk

c_s:    ; nSold^Znew
        SJP     gettext
        SJP     settarget
        SJP     gettext
        stxm    newp
        LDA     UL
        STA     (newn)
        LDA     UH
        STA     (newn+1)
cs1:    SJP     nextn
        jcr     cmd
        SJP     find
        BCS     cs2
        LDI     A,#'#
        JMP     brk
cs2:    ; delete the old text before the pointer, insert the new one
        ldxm    cpp
        stxm    to
        LDA     XL
        SEC
        SBC     (tgtn)
        STA     XL
        LDA     XH
        SBC     (tgtn+1)
        STA     XH
        stxm    from
        SJP     delrange
        ldxm    newp
        ldum    newn
        LDA     UL
        BZR     cs3
        LDA     UH
        BZS     cs1
cs3:    SJP     insert
        BCH     cs1

; SETTARGET: the text to find is X, length U.
settarget:
        stxm    tgtp
        LDA     UL
        STA     (tgtn)
        LDA     UH
        STA     (tgtn+1)
        RTN

; FIND: look for the target from the pointer. Found: C set, the
; pointer after it.
find:   ldxm    cpp
fd1:    stxm    tmp2            ; the start of a try
        ldym    tgtp
        ldum    tgtn
fd2:    LDA     UL              ; all of it matched?
        BZR     fd3
        LDA     UH
        BZS     fd5
fd3:    PSH     Y
        ldym    bufe            ; the end of the buffer?
        SJP     cmpxy
        POP     Y
        BZS     fd6
        LDA     (Y)
        CPA     (X)
        BZR     fd4
        INC     X
        INC     Y
        DEC     U
        BCH     fd2
fd4:    ldxm    tmp2            ; the next start
        INC     X
        BCH     fd1
fd5:    stxm    cpp
        SEC
        RTN
fd6:    REC
        RTN

;-------------------------------------------------------------------------
; Files

c_a:    ; nA: append n lines (#A, 0A: all)
        SJP     iszero
        BZR     ca1
        LDI     A,#0xFF
        STA     (num)
        STA     (num+1)
ca1:    SJP     nextn
        jcr     cmd
ca2:    SJP     getsrc          ; one line
        jcr     cmd             ; end of the file
        ldxm    bufe
        ldym    bmax
        SJP     cmpxy
        BCR     ca3
        LDI     A,#'>
        JMP     brk
ca3:    LDA     (ch)
        STA     (X)
        INC     X
        stxm    bufe
        LDA     (ch)
        CPI     A,#LF
        BZR     ca2
        BCH     ca1

c_w:    ; nW: write n lines from the top, and remove them
        SJP     writen
        JMP     cmd

; WRITEN: write num lines from the top of the buffer to the new file.
writen: ldxm    bufb
        stxm    from
wn1:    SJP     nextn
        BCR     wn2
        SJP     nextline
        BCH     wn1
wn2:    stxm    to
        ldxm    from
wn3:    ldym    to
        SJP     cmpxy
        BZS     wn4
        LDA     (X)
        PSH     X
        SJP     putout
        POP     X
        INC     X
        BCH     wn3
wn4:    ldxm    cpp             ; the pointer stays on its text
        stxm    tmp2
        SJP     delrange0
        RTN

c_e:    SJP     save
        JMP     WBOOTV

c_h:    SJP     save            ; save, then edit the new file again
        LDI     S,#stktop-1
        JMP     init

c_q:    pmsg    m_quit
        bdos    C_READ
        ANI     A,#0x5F
        CPI     A,#'Y
        jnz     cmdloop
        ld_y    tfcb
        bdos    F_CLOSE
        ld_y    tfcb
        bdos    F_DELETE
        JMP     WBOOTV

; SAVE: the buffer, then the rest of the file, to NAME.$$$; then
; NAME.TYP -> NAME.BAK, NAME.$$$ -> NAME.TYP.
save:   LDI     A,#0xFF
        STA     (num)
        STA     (num+1)
        SJP     writen
sv1:    SJP     getsrc
        BCR     sv2
        SJP     putout
        BCH     sv1
sv2:    LDI     A,#CTLZ         ; ^Z to the end of the record
        SJP     putout
sv3:    LDA     (optr)
        BZS     sv4
        LDI     A,#CTLZ
        SJP     putout
        BCH     sv3
sv4:    ld_y    tfcb
        bdos    F_CLOSE
        CPI     A,#0xFF
        BZR     sv5
        pmsg    m_wrerr
        JMP     WBOOTV
sv5:    ; NAME.BAK goes, NAME.TYP becomes NAME.BAK
        ld_x    ofcb
        ld_y    rfcb
        SJP     cpfcb
        LDI     A,#'B
        STA     (rfcb+9)
        LDI     A,#'A
        STA     (rfcb+10)
        LDI     A,#'K
        STA     (rfcb+11)
        ld_y    rfcb
        bdos    F_DELETE
        ld_x    ofcb            ; rename: old name at 0, new at 16
        ld_y    rfcb
        SJP     cpfcb
        ld_x    ofcb
        ld_y    rfcb+16
        SJP     cpfcb
        LDI     A,#'B
        STA     (rfcb+16+9)
        LDI     A,#'A
        STA     (rfcb+16+10)
        LDI     A,#'K
        STA     (rfcb+16+11)
        ld_y    rfcb
        bdos    F_RENAME
        ; NAME.$$$ becomes NAME.TYP
        ld_x    tfcb
        ld_y    rfcb
        SJP     cpfcb
        ld_x    ofcb
        ld_y    rfcb+16
        SJP     cpfcb
        ld_y    rfcb
        bdos    F_RENAME
        RTN

; GETSRC: A = the next character of the file; C clear at its end.
getsrc: LDA     (srceof)
        BZR     gs9
        LDA     (sptr)
        CPI     A,#128
        BZR     gs1
        ld_y    sbuf
        bdos    F_DMAOFF
        ld_y    sfcb
        bdos    F_READ
        CPI     A,#0
        BZR     gs8
        LDI     A,#0
        STA     (sptr)
gs1:    ld_x    sbuf
        ADR     X
        LDA     (sptr)
        INC     A
        STA     (sptr)
        LDA     (X)
        CPI     A,#CTLZ
        BZS     gs8
        STA     (ch)
        SEC
        RTN
gs8:    LDI     A,#1
        STA     (srceof)
gs9:    REC
        RTN

; PUTOUT: write A to the new file.
putout: STA     (ch)
        ld_x    obuf
        LDA     (optr)
        ADR     X
        LDA     (ch)
        STA     (X)
        LDA     (optr)
        INC     A
        STA     (optr)
        CPI     A,#128
        BZR     po1
        LDI     A,#0
        STA     (optr)
        ld_y    obuf
        bdos    F_DMAOFF
        ld_y    tfcb
        bdos    F_WRITE
        CPI     A,#0
        BZS     po1
        pmsg    m_wrerr
        JMP     WBOOTV
po1:    RTN

; CPFCB: copy the drive and name (12 bytes) of the FCB at X to Y, and
; clear the rest (24 bytes).
cpfcb:  LDI     UL,#11
cpf1:   LDA     (X)
        STA     (Y)
        INC     X
        INC     Y
        LOP     .+2-cpf1
        LDI     A,#0
        LDI     UL,#23
cpf2:   STA     (Y)
        INC     Y
        LOP     .+2-cpf2
        RTN

;-------------------------------------------------------------------------
; The buffer

; CMPXY: compare X with Y: Z if equal, C set if X >= Y.
cmpxy:  LDA     XH
        CPA     YH
        BZR     cmy1
        LDA     XL
        CPA     YL
cmy1:   RTN

; LSTART: X = the start of the line of X.
lstart: ldym    bufb
ls1:    SJP     cmpxy
        BZS     ls2
        DEC     X
        LDA     (X)
        CPI     A,#LF
        BZR     ls1
        INC     X
ls2:    RTN

; NEXTLINE: X moves past the next LF (or to the end).
nextline:
        ldym    bufe
nl1:    SJP     cmpxy
        BZS     nl2
        LDA     (X)
        INC     X
        CPI     A,#LF
        BZR     nl1
nl2:    RTN

; PREVLINE: X, at a line start, moves to the start of the line before.
prevline:
        ldym    bufb
        SJP     cmpxy
        BZS     pl1
        DEC     X
        JMP     lstart
pl1:    RTN

; TYPERANGE: print the buffer from (from) to (to).
typerange:
        ldxm    from
tr1:    ldym    to
        SJP     cmpxy
        BCS     tr2
        LDA     (X)
        SJP     putc
        INC     X
        PSH     X
        SJP     brkkey
        POP     X
        BCR     tr1
tr2:    RTN

; BRKKEY: C set if a key was pressed (it is read).
brkkey: bdos    C_STAT
        CPI     A,#0
        BZS     bk1
        bdos    C_READ
        SEC
        RTN
bk1:    REC
        RTN

; DELRANGE: delete the text from (from) to (to); the pointer goes to
; (from). DELRANGE0: the same, the pointer is in tmp2 and moves with
; its text.
delrange:
        ldxm    from
        stxm    tmp2
delrange0:
        ; n = to - from
        ldxm    to
        ldym    from
        LDA     XL
        SEC
        SBC     YL
        STA     UL
        LDA     XH
        SBC     YH
        STA     UH
        BCR     dr9             ; to < from: nothing
        ; move [to, bufe) down to from
        ldym    from
        ldxm    to
dr1:    PSH     Y
        ldym    bufe
        SJP     cmpxy
        POP     Y
        BZS     dr2
        LIN     X
        SIN     Y
        BCH     dr1
dr2:    stym    bufe
        ; the pointer: tmp2 - n if after to, from if inside
        ldxm    tmp2
        ldym    to
        SJP     cmpxy
        BCS     dr3
        ldym    from
        SJP     cmpxy
        BCR     dr4             ; before from: stays
        ldxm    from
        BCH     dr4
dr3:    LDA     XL
        SEC
        SBC     UL
        STA     XL
        LDA     XH
        SBC     UH
        STA     XH
dr4:    stxm    cpp
dr9:    RTN

; INSERT: insert U bytes from X at the pointer, which moves past them.
insert: stxm    insp
        LDA     UL
        STA     (insn)
        LDA     UH
        STA     (insn+1)
        ; room? bufe + n <= bmax
        ldxm    bufe
        LDA     XL
        REC
        ADC     UL
        STA     XL
        LDA     XH
        ADC     UH
        STA     XH
        BCS     in9
        ldym    bmax
        SJP     cmpxy
        BZS     in1
        BCS     in9
in1:    ; move [cpp, bufe) up by n: from the end down
        ; X = new end, Y = old end
        stxm    tmp2            ; the new end
        ldym    bufe
        ldxm    tmp2
in2:    PSH     X
        ldxm    cpp
        SJP     cmpyx           ; Y == cpp?
        POP     X
        BZS     in3
        DEC     X
        DEC     Y
        LDA     (Y)
        STA     (X)
        BCH     in2
in3:    ldxm    tmp2
        stxm    bufe
        ; copy the text in
        ldxm    insp
        ldym    cpp
        ldum    insn
in4:    LDA     UL
        BZR     in5
        LDA     UH
        BZS     in6
in5:    LIN     X
        SIN     Y
        DEC     U
        BCH     in4
in6:    stym    cpp
        RTN
in9:    LDI     A,#'>
        JMP     brk

; CMPYX: Z if Y = X.
cmpyx:  LDA     YH
        CPA     XH
        BZR     cmx1
        LDA     YL
        CPA     XL
cmx1:   RTN

        .include "lib.inc"

;-------------------------------------------------------------------------

m_noname: .ascii "NO FILE NAME$"
m_new:  .ascii  "NEW FILE$"
m_nodir: .ascii "NO DIRECTORY SPACE$"
m_wrerr: .ascii "DISK WRITE ERROR$"
m_brk1: .ascii  /BREAK "$/
m_brk2: .ascii  /" AT $/
m_quit: .ascii  "Q-(Y/N)?$"
crlfs:  .db     CR,LF
zero:   .db     0

lp:     .ds     2
num:    .ds     2
neg:    .ds     1
hasnum: .ds     1
stay:   .ds     1
cmdch:  .ds     1
cnt:    .ds     1
ch:     .ds     1
tmp:    .ds     1
tmp2:   .ds     2
bufb:   .ds     2               ; the buffer: bufb .. bufe
bufe:   .ds     2
bmax:   .ds     2
cpp:    .ds     2               ; the pointer
from:   .ds     2
to:     .ds     2
tgtp:   .ds     2
tgtn:   .ds     2
newp:   .ds     2
newn:   .ds     2
insp:   .ds     2
insn:   .ds     2
srceof: .ds     1
sptr:   .ds     1
optr:   .ds     1
ofcb:   .ds     36              ; NAME.TYP, as given
sfcb:   .ds     36              ; the source
tfcb:   .ds     36              ; NAME.$$$
rfcb:   .ds     52              ; for the renames (cpfcb at +16)
sbuf:   .ds     128
obuf:   .ds     128
lbuf:   .ds     130

        .ds     96
stktop:

bufbeg:                         ; the text buffer
