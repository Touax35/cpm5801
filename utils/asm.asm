; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; ASM: the LH5801 assembler of CP/M-5801. A new two-pass assembler in
; the manner of the CP/M 2.2 ASM, for the LH5801 instructions written
; as AS5801 writes them (its forms come from ../as5801).
;
; "ASM NAME" reads NAME.ASM and writes NAME.HEX (Intel HEX) and
; NAME.PRN (the listing). "ASM NAME.shp" chooses the drives as in
; CP/M: s is the drive of the source, h of the HEX file (Z: none), p
; of the listing (X: the console, Z: none). LOAD makes the .COM.
;
; A line:   [label[:]]  [operation  [operands]]  [; comment]
;   A label starts in column 1, or ends with ':' anywhere.
;   name = expr  or  name EQU expr  defines a constant.
; Directives (a '.' before them is allowed, as in ASxxxx):
;   ORG e   DS e   DB e|'text',...   DW e,... (high byte first, as
;   .dw)   ASCII /text/   END   (AREA, TITLE, MODULE, SBTTL: ignored)
; Expressions: numbers (123, 0x7F, 7FH), 'c (or 'c'), symbols, '.' or
;   '$' for the location, ( ), unary - + < (low byte) > (high byte),
;   * / then + - & |, from left to right.
; Branches take a label (the forward or backward form is chosen), or
;   +n / -n. LOP takes the raw distance: LOP .+2-label. VEJ takes its
;   vector: VEJ 0xC0.
; Symbols: 13 significant characters, upper and lower case the same.
; Errors, a letter in column 1 of the listing (and on the console):
;   O unknown operation   S syntax   U undefined symbol
;   M defined more than once   P phase (value changed in pass 2)
;   R branch out of range

        .title  asm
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
        .macro  jcs     l               ; jump if C is set
        BCR     .+5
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
        .macro  stum v                  ; (v) = U, changes A
        LDA     UL
        STA     (v)
        LDA     UH
        STA     (v+1)
        .endm

SYMLEN  =       13              ; a symbol: 13 characters, flags, value
SYMSZ   =       16
LMAX    =       127             ; the longest line kept
NOFILE  =       0xFF            ; drive codes: no file, the console
CONSOLE =       0xFE

start:  LDI     S,#stktop-1     ; ASM ends with a warm boot
        pmsg    m_sign
        SJP     setup
        LDI     A,#0
        STA     (nerr)
        STA     (nerr+1)
        LDI     A,#1
        STA     (pass)
        ld_x    symtab
        stxm    symend

passlp: SJP     opsrc
        LDI     A,#0
        STA     (loc)
        STA     (ended)
        LDI     A,#1
        STA     (loc+1)         ; 0100H
pl1:    SJP     readln
        BCS     pl3
        SJP     doline
        LDA     (pass)
        CPI     A,#2
        BZR     pl2
        SJP     listln
pl2:    LDA     (ended)
        BZS     pl1
pl3:    LDA     (pass)
        CPI     A,#2
        BZS     fin
        LDI     A,#2
        STA     (pass)
        SJP     mkout
        JMP     passlp

fin:    SJP     hclose
        SJP     pclose
        LDA     (loc+1)
        SJP     phex
        LDA     (loc)
        SJP     phex
        LDI     A,#'H
        SJP     putc
        SJP     crlf
        ldxm    nerr
        SJP     pdecn
        pmsg    m_errs
        pmsg    m_end
        JMP     WBOOTV

;-------------------------------------------------------------------------
; Files

; SETUP: the drives and the file control blocks.
setup:  LDA     (FCB+1)
        CPI     A,#0x20
        BZR     su1
        pmsg    m_nosrc
        JMP     WBOOTV
su1:    LDA     (FCB)
        STA     (sdrv)
        STA     (hdrv)
        STA     (pdrv)
        LDA     (FCB+9)         ; .shp: the drives
        CPI     A,#0x20
        BZS     su4
        SJP     drvof
        STA     (sdrv)
        LDA     (FCB+10)
        CPI     A,#'Z
        BZS     su2
        SJP     drvof
        BCH     su2a
su2:    LDI     A,#NOFILE
su2a:   STA     (hdrv)
        LDA     (FCB+11)
        CPI     A,#'Z
        BZS     su3
        CPI     A,#'X
        BZS     su3b
        SJP     drvof
        BCH     su3a
su3:    LDI     A,#NOFILE
        BCH     su3a
su3b:   LDI     A,#CONSOLE
su3a:   STA     (pdrv)
su4:    ld_y    sfcb
        ld_x    t_asm
        LDA     (sdrv)
        SJP     mkfcb
        ld_y    hfcb
        ld_x    t_hex
        LDA     (hdrv)
        SJP     mkfcb
        ld_y    pfcb
        ld_x    t_prn
        LDA     (pdrv)
        SJP     mkfcb
        LDA     (0x0006)        ; the top of memory: below the BDOS
        DEC     A
        STA     (memtop)
        RTN

; DRVOF: A = the drive code of the letter A (A: 1).
drvof:  SEC
        SBI     A,#0x40
        ANI     A,#0x0F
        BZR     dv9
        LDI     A,#16
dv9:    RTN

; MKFCB: the FCB at Y for drive A, the name in FCB, the type at X.
mkfcb:  STA     (Y)
        INC     Y
        PSH     X
        ld_x    FCB+1
        LDI     UL,#7
mf1:    LIN     X
        SIN     Y
        LOP     .+2-mf1
        POP     X
        LDI     UL,#2
mf2:    LIN     X
        SIN     Y
        LOP     .+2-mf2
        LDI     A,#0
        LDI     UL,#23
mf3:    SIN     Y
        LOP     .+2-mf3
        RTN

; OPSRC: open the source, from its start.
opsrc:  LDI     A,#0
        STA     (sfcb+12)
        STA     (sfcb+32)
        STA     (seof)
        LDI     A,#128
        STA     (ipos)
        ld_y    sfcb
        bdos    F_OPEN
        CPI     A,#0xFF
        BZR     os1
        pmsg    m_nosrc
        JMP     WBOOTV
os1:    RTN

; SGETC: A = the next character of the source; EOF at its end.
; Changes Y and U.
sgetc:  LDA     (seof)
        BZR     sg9
        LDA     (ipos)
        CPI     A,#128
        BZR     sg1
        PSH     X
        ld_y    ibuf
        bdos    F_DMAOFF
        ld_y    sfcb
        bdos    F_READ
        POP     X
        CPI     A,#0
        BZR     sg8
        LDI     A,#0
        STA     (ipos)
sg1:    ld_y    ibuf
        ADR     Y
        LDA     (Y)
        STA     (tc)
        LDA     (ipos)
        INC     A
        STA     (ipos)
        LDA     (tc)
        CPI     A,#EOF
        BZS     sg8
        RTN
sg8:    LDI     A,#1
        STA     (seof)
sg9:    LDI     A,#EOF
        RTN

; READLN: the next line in lbuf, ended by 0; C set at the end of the
; source.
readln: ld_x    lbuf
        LDI     A,#0
        STA     (lnn)
rl1:    SJP     sgetc
        CPI     A,#EOF
        BZS     rl8
        CPI     A,#LF
        BZS     rl9
        CPI     A,#CR
        BZS     rl1
        STA     (tc)
        LDA     (lnn)
        CPI     A,#LMAX
        BZS     rl1             ; too long: the rest is lost
        INC     A
        STA     (lnn)
        LDA     (tc)
        SIN     X
        BCH     rl1
rl8:    LDA     (lnn)
        BZR     rl9
        SEC
        RTN
rl9:    LDI     A,#0
        STA     (X)
        REC
        RTN

; MKOUT: make the HEX and PRN files, before pass 2.
mkout:  LDI     A,#0
        STA     (hpos)
        STA     (hcnt)
        STA     (ppos)
        LDA     (hdrv)
        CPI     A,#NOFILE
        BZS     mo1
        ld_y    hfcb
        bdos    F_DELETE
        ld_y    hfcb
        bdos    F_MAKE
        CPI     A,#0xFF
        BZS     mo8
mo1:    LDA     (pdrv)
        CPI     A,#CONSOLE
        BCS     mo2
        ld_y    pfcb
        bdos    F_DELETE
        ld_y    pfcb
        bdos    F_MAKE
        CPI     A,#0xFF
        BZS     mo8
mo2:    RTN
mo8:    pmsg    m_nodir
        JMP     WBOOTV

; HPUTC: A to the HEX file.
hputc:  STA     (tc)
        LDA     (hpos)
        CPI     A,#128
        BZR     hp1
        SJP     hwrite
        LDI     A,#0
hp1:    ld_y    hbuf
        ADR     Y
        LDA     (tc)
        STA     (Y)
        LDA     (hpos)
        INC     A
        STA     (hpos)
        RTN

hwrite: ld_y    hbuf
        bdos    F_DMAOFF
        ld_y    hfcb
        bdos    F_WRITE
        CPI     A,#0
        BZS     hw1
wrerr:  pmsg    m_wrerr
        JMP     WBOOTV
hw1:    LDI     A,#0
        STA     (hpos)
        RTN

; PPUTC: A to the listing.
pputc:  STA     (tc)
        LDA     (pdrv)
        CPI     A,#CONSOLE
        BZS     pp5
        CPI     A,#NOFILE
        BZS     pp6
        LDA     (ppos)
        CPI     A,#128
        BZR     pp1
        SJP     pwrite
        LDI     A,#0
pp1:    ld_y    pbuf
        ADR     Y
        LDA     (tc)
        STA     (Y)
        LDA     (ppos)
        INC     A
        STA     (ppos)
pp6:    RTN
pp5:    LDA     (tc)
        JMP     putc

pwrite: ld_y    pbuf
        bdos    F_DMAOFF
        ld_y    pfcb
        bdos    F_WRITE
        CPI     A,#0
        BZR     wrerr
        LDI     A,#0
        STA     (ppos)
        RTN

; HBYTE: the byte A at loc, into the HEX records.
hbyte:  STA     (eb2)
        LDA     (hdrv)
        CPI     A,#NOFILE
        BZS     hb9
        LDA     (hcnt)
        BZS     hb2
        LDA     (hstart)        ; is loc = hstart + hcnt?
        REC
        ADC     (hcnt)
        STA     (tc)
        LDA     (hstart+1)
        ADI     A,#0
        CPA     (loc+1)
        BZR     hb1
        LDA     (tc)
        CPA     (loc)
        BZS     hb3
hb1:    SJP     hflush
hb2:    LDA     (loc)
        STA     (hstart)
        LDA     (loc+1)
        STA     (hstart+1)
hb3:    ld_y    hrec
        LDA     (hcnt)
        ADR     Y
        LDA     (eb2)
        STA     (Y)
        LDA     (hcnt)
        INC     A
        STA     (hcnt)
        CPI     A,#16
        BZR     hb9
        SJP     hflush
hb9:    RTN

; HFLUSH: write the HEX record.
hflush: LDA     (hcnt)
        BZS     hf9
        LDI     A,#':
        SJP     hputc
        LDI     A,#0
        STA     (hsum)
        LDA     (hcnt)
        SJP     hhex
        LDA     (hstart+1)
        SJP     hhex
        LDA     (hstart)
        SJP     hhex
        LDI     A,#0
        SJP     hhex
        LDI     A,#0
        STA     (hix)
hf1:    ld_y    hrec
        LDA     (hix)
        ADR     Y
        LDA     (Y)
        SJP     hhex
        LDA     (hix)
        INC     A
        STA     (hix)
        CPA     (hcnt)
        BZR     hf1
        LDI     A,#0
        SEC
        SBC     (hsum)
        SJP     hhex
        LDI     A,#CR
        SJP     hputc
        LDI     A,#LF
        SJP     hputc
        LDI     A,#0
        STA     (hcnt)
hf9:    RTN

; HHEX: A in hex to the HEX file, added to the checksum.
hhex:   STA     (hb)
        REC
        ADC     (hsum)
        STA     (hsum)
        LDA     (hb)
        SHR
        SHR
        SHR
        SHR
        SJP     hnib
        LDA     (hb)
        ANI     A,#0x0F
hnib:   CPI     A,#10
        BCS     hn1
        REC
        ADI     A,#'0
        JMP     hputc
hn1:    REC
        ADI     A,#'A-10
        JMP     hputc

; HCLOSE: the last record, the end record, and close.
hclose: LDA     (hdrv)
        CPI     A,#NOFILE
        BZS     hc9
        SJP     hflush
        ld_x    m_heof
hc0:    LDA     (X)
        BZS     hc1
        INC     X
        PSH     X
        SJP     hputc
        POP     X
        BCH     hc0
hc1:    LDA     (hpos)
        BZS     hc3
        CPI     A,#128
        BZS     hc2
        LDI     A,#EOF
        SJP     hputc
        BCH     hc1
hc2:    SJP     hwrite
hc3:    ld_y    hfcb
        bdos    F_CLOSE
hc9:    RTN

; PCLOSE: close the listing.
pclose: LDA     (pdrv)
        CPI     A,#CONSOLE
        BCS     pc9
pc1:    LDA     (ppos)
        BZS     pc3
        CPI     A,#128
        BZS     pc2
        LDI     A,#EOF
        SJP     pputc
        BCH     pc1
pc2:    SJP     pwrite
pc3:    ld_y    pfcb
        bdos    F_CLOSE
pc9:    RTN

;-------------------------------------------------------------------------
; The listing

; LPUTC: A to the listing, and to the console for a line in error.
; Keeps X and Y.
lputc:  PSH     X
        PSH     Y
        STA     (lc)
        SJP     pputc
        LDA     (lcon)
        BZS     lp1
        LDA     (lc)
        SJP     putc
lp1:    POP     Y
        POP     X
        RTN

lhex:   STA     (lb)
        SHR
        SHR
        SHR
        SHR
        SJP     lnib
        LDA     (lb)
        ANI     A,#0x0F
lnib:   CPI     A,#10
        BCS     ln1
        REC
        ADI     A,#'0
        BCH     lputc
ln1:    REC
        ADI     A,#'A-10
        BCH     lputc

; LISTLN: the listing line: error, address (or value), up to 4 bytes
; ('+' if there are more), the source line.
listln: LDI     A,#0
        STA     (lcon)
        LDA     (errc)
        CPI     A,#0x20
        BZS     ll1
        LDA     (nerr)
        REC
        ADI     A,#1
        STA     (nerr)
        LDA     (nerr+1)
        ADI     A,#0
        STA     (nerr+1)
        LDA     (pdrv)
        CPI     A,#CONSOLE
        BZS     ll1
        LDI     A,#1
        STA     (lcon)
ll1:    LDA     (errc)
        SJP     lputc
        LDA     (lflag)
        BZR     ll2
        LDI     A,#15
        STA     (cnt)
ll1a:   LDI     A,#0x20
        SJP     lputc
        LDA     (cnt)
        DEC     A
        STA     (cnt)
        BZR     ll1a
        BCH     ll5
ll2:    LDI     A,#0x20
        SJP     lputc
        LDA     (lflag)
        CPI     A,#2
        BZS     ll3
        LDA     (lnloc+1)
        SJP     lhex
        LDA     (lnloc)
        SJP     lhex
        BCH     ll4
ll3:    LDA     (val+1)
        SJP     lhex
        LDA     (val)
        SJP     lhex
ll4:    LDI     A,#0x20
        SJP     lputc
        LDI     A,#0
        STA     (cnt)
ll4a:   LDA     (cnt)
        CPA     (obn)
        BCS     ll4b
        ld_y    obuf
        ADR     Y
        LDA     (Y)
        SJP     lhex
        BCH     ll4c
ll4b:   LDI     A,#0x20
        SJP     lputc
        LDI     A,#0x20
        SJP     lputc
ll4c:   LDA     (cnt)
        INC     A
        STA     (cnt)
        CPI     A,#4
        BZR     ll4a
        LDA     (obn)
        CPI     A,#5
        BCR     ll4d
        LDI     A,#'+
        BCH     ll4e
ll4d:   LDI     A,#0x20
ll4e:   SJP     lputc
ll5:    ld_x    lbuf
ll6:    LDA     (X)
        BZS     ll7
        INC     X
        SJP     lputc
        BCH     ll6
ll7:    LDI     A,#CR
        SJP     lputc
        LDI     A,#LF
        JMP     lputc

;-------------------------------------------------------------------------
; A line

; SETERR: the error A for this line (the first one stays).
seterr: STA     (tc)
        LDA     (errc)
        CPI     A,#0x20
        BZR     se1
        LDA     (tc)
        STA     (errc)
se1:    RTN

; DOLINE: assemble the line in lbuf.
doline: LDI     A,#0x20
        STA     (errc)
        LDI     A,#0
        STA     (obn)
        STA     (lflag)
        STA     (haslab)
        LDA     (loc)
        STA     (lnloc)
        LDA     (loc+1)
        STA     (lnloc+1)
        ld_x    lbuf
        LDA     (X)
        SJP     isid1
        BCR     dl2
        SJP     getid           ; a label isno column 1
        SJP     cplab
        LDA     (X)
        CPI     A,#':
        BZR     dl3
        INC     X
        LDA     (X)
        CPI     A,#':
        BZR     dl3
        INC     X
        BCH     dl3
dl2:    SJP     atend
        BZR     dl2a
        RTN                     ; nothing, or a comment
dl2a:   CPI     A,#'.
        BZS     dlop
        SJP     isid1
        BCS     dl2b
        JMP     dlbad
dl2b:   SJP     getid
        SJP     skipbl
        CPI     A,#':
        BZR     dl25
        INC     X               ; "name:"
        LDA     (X)
        CPI     A,#':
        BZR     dl24
        INC     X
dl24:   SJP     cplab
        BCH     dl3
dl25:   CPI     A,#'=
        BZR     dlop2           ; the name is the operation
        SJP     cplab           ; "name = e"
        BCH     dleq
dl3:    SJP     atend           ; after a label
        BZR     dl4
        JMP     deflab          ; a label alone
dl4:    CPI     A,#'=
        BZR     dlop
dleq:   INC     X
        LDA     (X)
        CPI     A,#'=
        BZR     dq1
        INC     X
dq1:    LDA     (X)
        CPI     A,#':
        BZR     dq2
        INC     X
dq2:    JMP     doequ
dlop:   LDA     (X)             ; the operation
        CPI     A,#'.
        BZR     dl5
        INC     X
dl5:    LDA     (X)
        SJP     isid1
        BCS     dl6
        LDI     A,#'O
        SJP     seterr
        JMP     deflab
dl6:    SJP     getid
dlop2:  SJP     finddir
        BCR     dlins
        LDA     (jmpv+1)
        CPI     A,#>d_equ
        BZR     dd1
        LDA     (jmpv+2)
        CPI     A,#<d_equ
        BZR     dd1
        JMP     doequ
dd1:    SJP     deflab
        JMP     jmpv
dlins:  PSH     X               ; the mnemonic, kept from deflab
        ld_x    sname
        ld_y    oname
        LDI     UL,#3
dli1:   LIN     X
        SIN     Y
        LOP     .+2-dli1
        POP     X
        SJP     deflab
        LDI     A,#1
        STA     (lflag)
        stxm    opx
        JMP     doinst
dlbad:  LDI     A,#'S
        JMP     seterr

; CPLAB: the label is sname.
cplab:  PSH     X
        ld_x    sname
        ld_y    lname
        LDI     UL,#SYMLEN-1
cl1:    LIN     X
        SIN     Y
        LOP     .+2-cl1
        LDI     A,#1
        STA     (haslab)
        POP     X
        RTN

; CPL2S: sname = the label.
cpl2s:  PSH     X
        ld_x    lname
        ld_y    sname
        LDI     UL,#SYMLEN-1
c2s1:   LIN     X
        SIN     Y
        LOP     .+2-c2s1
        POP     X
        RTN

; DEFLAB: define the label, if any, at loc.
deflab: LDA     (haslab)
        BZS     dfl9
        SJP     cpl2s
        LDA     (loc)
        STA     (val)
        LDA     (loc+1)
        STA     (val+1)
        LDI     A,#0
        STA     (deq)
        SJP     defsym
        LDI     A,#1
        STA     (lflag)
dfl9:   RTN

; DOEQU: label = the expression at X.
doequ:  LDA     (haslab)
        BZS     dlbad
        SJP     expr1
        BCR     dqe9
        stym    val
        LDI     A,#2
        STA     (lflag)
        LDI     A,#1
        STA     (deq)
        SJP     cpl2s
        JMP     defsym
dqe9:   RTN

; FINDDIR: is sname a directive? C set if so, its routine in jmpv.
finddir: PSH    X
        ld_x    dirtab
fd1:    LDA     (X)
        BZS     fd8
        PSH     X
        ld_y    sname
        LDI     UL,#5
fd2:    LIN     X
        CPA     (Y)
        BZR     fd3
        INC     Y
        LOP     .+2-fd2
        LDA     (Y)
        CPI     A,#0x20
        BZR     fd3
        LDA     (X)
        STA     (jmpv+1)
        INC     X
        LDA     (X)
        STA     (jmpv+2)
        POP     X
        POP     X
        SEC
        RTN
fd3:    POP     X
        LDI     A,#8
        ADR     X
        BCH     fd1
fd8:    POP     X
        REC
        RTN

jmpv:   JMP     0

;-------------------------------------------------------------------------
; Directives (X after the directive)

d_org:  SJP     expr1
        BCR     dx9
        stym    loc
        stym    lnloc
        LDI     A,#1
        STA     (lflag)
dx9:    RTN

d_ds:   SJP     expr1
        BCR     dx9
        LDI     A,#1
        STA     (lflag)
        LDA     (loc)
        REC
        ADC     YL
        STA     (loc)
        LDA     (loc+1)
        ADC     YH
        STA     (loc+1)
        RTN

d_end:  LDI     A,#1
        STA     (ended)
d_ign:  RTN

; DOEQU handles EQU: the caller tells it by this address, so it must
; differ from d_ign.
d_equ:  RTN

d_db:   LDI     A,#1
        STA     (lflag)
db1:    SJP     skipbl
        CPI     A,#0x27
        BZR     db1a
        SJP     isstr
        BCS     db3
        BCH     db1b
db1a:   CPI     A,#0x22
        BZS     db3
db1b:   LDI     A,#0
        STA     (undf)
        SJP     expr
        BCR     dbbad
        LDA     YL
        SJP     emit
db2:    SJP     skipbl
        CPI     A,#0x2C
        BZR     db8
        INC     X
        BCH     db1
db3:    STA     (q)
        INC     X
db4:    LDA     (X)
        BZS     dbbad
        INC     X
        CPA     (q)
        BZS     db2
        SJP     emit
        BCH     db4
db8:    SJP     atend
        BZS     db9
dbbad:  LDI     A,#'S
        JMP     seterr
db9:    RTN

; ISSTR: is the ' at X a string? Yes (C set, A = ') if its closing
; quote is followed by ',' or the end; otherwise it is 'c.
isstr:  PSH     X
is1:    INC     X
        LDA     (X)
        BZS     is8
        CPI     A,#0x27
        BZR     is1
        INC     X
        SJP     atend
        BZS     is9
        CPI     A,#0x2C
        BZS     is9
is8:    POP     X
        REC
        RTN
is9:    POP     X
        LDI     A,#0x27
        SEC
        RTN

d_asc:  LDI     A,#1
        STA     (lflag)
        SJP     skipbl
        CPI     A,#0
        BZS     dbbad
        BCH     db3

d_dw:   LDI     A,#1
        STA     (lflag)
dw1:    LDI     A,#0
        STA     (undf)
        SJP     expr
        BCR     dbbad
        LDA     YH
        SJP     emit
        LDA     YL
        SJP     emit
        SJP     skipbl
        CPI     A,#0x2C
        BZR     db8
        INC     X
        BCH     dw1

; EXPR1: Y = the expression at X, which ends the line. C clear (and
; an error) if not.
expr1:  LDI     A,#0
        STA     (undf)
        SJP     expr
        BCR     ex1b
        SJP     atend
        BZR     ex1b
        SEC
        RTN
ex1b:   LDI     A,#'S
        SJP     seterr
        REC
        RTN

;-------------------------------------------------------------------------
; Instructions

; DOINST: the instruction sname, its operands at (opx).
doinst: LDA     (oname+3)
        CPI     A,#0x20
        BZR     di0
        ld_y    dis_mn+3        ; find the mnemonic
        LDI     A,#1
        STA     (mnidx)
di1:    LDA     YH
        CPI     A,#>dis_fa
        BZR     di2
        LDA     YL
        CPI     A,#<dis_fa
        BZR     di2
di0:    LDI     A,#'O
        JMP     seterr
di2:    PSH     Y
        ld_x    oname
        LDI     UL,#2
di3:    LIN     Y
        CPA     (X)
        BZR     di4
        INC     X
        LOP     .+2-di3
        POP     Y
        BCH     di5a
di4:    POP     Y
        LDI     A,#3
        ADR     Y
        LDA     (mnidx)
        INC     A
        STA     (mnidx)
        BCH     di1
di5a:   ld_y    as_tab          ; try its forms
di5:    LDA     YH
        CPI     A,#>as_end
        BZR     di5b
        LDA     YL
        CPI     A,#<as_end
        BZR     di5b
        LDI     A,#'S
        JMP     seterr
di5b:   LDA     (Y)
        CPA     (mnidx)
        BZR     di6
        stym    ent
        INC     Y
        LDA     (Y)             ; the format
        ld_x    dis_fa
        ADR     X
        ADR     X
        LDA     (X)
        STA     (fs+1)
        INC     X
        LDA     (X)
        STA     (fs)
        SJP     match
        BCS     di7
        ldym    ent
di6:    LDI     A,#4
        ADR     Y
        BCH     di5
di7:    ldym    ent             ; it matches: the code
        INC     Y
        INC     Y
        LDA     (Y)
        STA     (fl)
        INC     Y
        LDA     (Y)
        STA     (opc)
        LDA     (fl)
        ANI     A,#1
        BZS     di8
        LDI     A,#0xFD
        SJP     emit
di8:    LDA     (opc)
        BZR     di9
        LDA     (fl)
        ANI     A,#2
        BZS     di9
        LDA     (v0)            ; VEJ: the value is the code
        JMP     emit
di9:    LDA     (opc)
        SJP     emit
        LDI     A,#0
        STA     (nv)
        ldym    fs
        stym    fp
de1:    ldym    fp
        LIN     Y
        STA     (fc)
        stym    fp
        LDA     (fc)
        BZS     de9
        CPI     A,#'@
        BZS     de2
        CPI     A,#'$
        BZS     de3
        CPI     A,#'<
        BZS     de3
        CPI     A,#'>
        BZS     de3
        BCH     de1
de2:    SJP     getv
        LDA     YH
        SJP     emit
        LDA     YL
        SJP     emit
        BCH     de1
de3:    SJP     getv
        LDA     YL
        SJP     emit
        BCH     de1
de9:    RTN

; GETV: Y = the next value of the operands.
getv:   LDA     (nv)
        INC     A
        STA     (nv)
        CPI     A,#1
        BZR     gv2
        ldym    v0
        RTN
gv2:    ldym    v1
        RTN

; PUTV: Y is the next value of the operands.
putv:   LDA     (nv)
        INC     A
        STA     (nv)
        CPI     A,#1
        BZR     pv2
        stym    v0
        RTN
pv2:    stym    v1
        RTN

; MATCH: do the operands at (opx) have the format at (fs)? C set if
; so, their values in v0, v1. '@' '$' '%': a value; '>' '<': a branch
; forward, back; other characters stand for themselves.
match:  ldxm    opx
        ldym    fs
        stym    fp
        LDI     A,#0
        STA     (nv)
        STA     (undf)
ma1:    ldym    fp
        LIN     Y
        STA     (fc)
        stym    fp
        LDA     (fc)
        BZS     ma8
        CPI     A,#'@
        BZS     mav
        CPI     A,#'$
        BZS     mav
        CPI     A,#'%
        BZS     mav
        CPI     A,#'>
        BZS     mafw
        CPI     A,#'<
        BZS     mabk
        SJP     skipbl          ; a character
        SJP     toupr
        CPA     (fc)
        BZR     mano
        INC     X
        BCH     ma1
ma8:    SJP     atend
        BZR     mano
        SEC
        RTN
mano:   REC
        RTN
mav:    SJP     expr
        BCR     mano
mok:    SJP     putv
        BCH     ma1
mfz:    LDI     YH,#0
        LDI     YL,#0
        BCH     mok

mafw:   SJP     skipbl          ; target - (loc+2), 0 to 255
        CPI     A,#'+
        BZS     mraw
        CPI     A,#'-
        BZS     mano
        SJP     expr
        BCR     mano
        LDA     (undf)
        BZR     mfz
        LDA     YL
        SEC
        SBC     (loc)
        STA     YL
        LDA     YH
        SBC     (loc+1)
        STA     YH
        LDA     YL
        SEC
        SBI     A,#2
        STA     YL
        LDA     YH
        SBI     A,#0
        STA     YH
        BZS     mok
        CPI     A,#0xFF
        BZR     mrng
        LDA     YL
        BZR     mano            ; back: the other form
mrng:   LDI     A,#'R
        SJP     seterr
        BCH     mok
mraw:   INC     X
        SJP     expr
        BCR     mano
        BCH     mok

mabk:   SJP     skipbl          ; (loc+2) - target, 1 to 255
        CPI     A,#'-
        BZS     mraw
        CPI     A,#'+
        BZS     mano
        SJP     expr
        BCR     mano
        LDA     (undf)
        BZR     mfz
        LDA     (loc)
        SEC
        SBC     YL
        STA     YL
        LDA     (loc+1)
        SBC     YH
        STA     YH
        LDA     YL
        REC
        ADI     A,#2
        STA     YL
        LDA     YH
        ADI     A,#0
        STA     YH
        BZR     mano            ; too far: the forward form says so
        LDA     YL
        BZS     mano            ; 0: the forward form
        BCH     mok

; EMIT: the byte A at loc. Keeps X and Y.
emit:   PSH     X
        PSH     Y
        STA     (eb)
        LDA     (pass)
        CPI     A,#2
        BZR     em8
        LDA     (obn)
        CPI     A,#4
        BCS     em1
        ld_y    obuf
        ADR     Y
        LDA     (eb)
        STA     (Y)
em1:    LDA     (obn)
        INC     A
        STA     (obn)
        LDA     (eb)
        SJP     hbyte
em8:    LDA     (loc)
        REC
        ADI     A,#1
        STA     (loc)
        LDA     (loc+1)
        ADI     A,#0
        STA     (loc+1)
        POP     Y
        POP     X
        RTN

;-------------------------------------------------------------------------
; Text

; SKIPBL: skip blanks and tabs at X; A = the next character.
skipbl: LDA     (X)
        CPI     A,#0x20
        BZS     sb1
        CPI     A,#9
        BZR     sb2
sb1:    INC     X
        BCH     skipbl
sb2:    RTN

; ATEND: Z set if only a comment, or nothing, is left; A = the next
; character.
atend:  SJP     skipbl
        CPI     A,#0
        BZS     ae9
        CPI     A,#0x3B
ae9:    RTN

; TOUPR: A in upper case.
toupr:  CPI     A,#'a
        BCR     tu9
        CPI     A,#'z+1
        BCS     tu9
        ANI     A,#0xDF
tu9:    RTN

; ISID1: C set if A starts a symbol (A in upper case).
isid1:  SJP     toupr
        CPI     A,#'_
        BZS     isyes
        CPI     A,#'A
        BCR     isno
        CPI     A,#'Z+1
        BCS     isno
isyes:  SEC
        RTN
isno:   REC
        RTN

; ISIDC: C set if A may follow in a symbol (A in upper case).
isidc:  SJP     isid1
        BCS     isyes
        CPI     A,#'0
        BCR     isno
        CPI     A,#'9+1
        BCS     isno
        SEC
        RTN

; GETID: the symbol at X to sname, in upper case, padded with blanks.
getid:  ld_y    sname
        LDI     A,#0x20
        LDI     UL,#SYMLEN-1
gi0:    SIN     Y
        LOP     .+2-gi0
        ld_y    sname
        LDI     A,#SYMLEN
        STA     (cnt)
gi1:    LDA     (X)
        SJP     isidc
        BCR     gi9
        INC     X
        STA     (tc)
        LDA     (cnt)
        BZS     gi1             ; full: skipped
        DEC     A
        STA     (cnt)
        LDA     (tc)
        SIN     Y
        BCH     gi1
gi9:    RTN

;-------------------------------------------------------------------------
; Symbols: SYMLEN characters, flags (1: defined, 2: more than once),
; value (low byte first)

; LOOKUP: Y = the entry of sname, C set; or C clear, Y = symend.
lookup: PSH     X
        ld_y    symtab
lk1:    LDA     YH
        CPA     (symend+1)
        BZR     lk2
        LDA     YL
        CPA     (symend)
        BZS     lk8
lk2:    PSH     Y
        ld_x    sname
        LDI     UL,#SYMLEN-1
lk3:    LIN     Y
        CPA     (X)
        BZR     lk4
        INC     X
        LOP     .+2-lk3
        POP     Y
        POP     X
        SEC
        RTN
lk4:    POP     Y
        LDI     A,#SYMSZ
        ADR     Y
        BCH     lk1
lk8:    POP     X
        REC
        RTN

; DEFSYM: define sname = (val); (deq) 1 for EQU. Keeps X.
defsym: PSH     X
        SJP     lookup
        BCS     ds5
        LDA     YH              ; a new one
        CPA     (memtop)
        BCR     ds1
        pmsg    m_symov
        JMP     WBOOTV
ds1:    ld_x    sname
        LDI     UL,#SYMLEN-1
ds2:    LIN     X
        SIN     Y
        LOP     .+2-ds2
        LDI     A,#1
        SIN     Y
        LDA     (val)
        SIN     Y
        LDA     (val+1)
        SIN     Y
        stym    symend
        BCH     ds9
ds5:    LDI     A,#SYMLEN
        ADR     Y
        LDA     (pass)
        CPI     A,#2
        BZS     ds7
        LDA     (Y)             ; pass 1: defined again
        ORI     A,#2
        STA     (Y)
        BCH     ds9
ds7:    LDA     (Y)
        ANI     A,#2
        BZS     ds8
        LDI     A,#'M
        SJP     seterr
        BCH     ds9
ds8:    INC     Y
        LDA     (deq)
        BZR     ds6
        LDA     (Y)             ; a label: the same value as isno pass 1?
        CPA     (val)
        BZR     dsp
        INC     Y
        LDA     (Y)
        CPA     (val+1)
        BZS     ds9
dsp:    LDI     A,#'P
        SJP     seterr
        BCH     ds9
ds6:    LDA     (val)
        SIN     Y
        LDA     (val+1)
        STA     (Y)
ds9:    POP     X
        RTN

;-------------------------------------------------------------------------
; Expressions: Y = the value of the expression at X, X after it; C
; clear on a syntax error. (undf) is set by an undefined symbol.

expr:   SJP     term
        BCR     ex9
ex1:    SJP     skipbl
        CPI     A,#'+
        BZS     ex2
        CPI     A,#'-
        BZS     ex3
        CPI     A,#'&
        BZS     ex4
        CPI     A,#'|
        BZS     ex5
        SEC
ex9:    RTN
ex2:    INC     X
        PSH     Y
        SJP     term
        POP     U
        BCR     ex9
        LDA     UL              ; Y = U + Y
        REC
        ADC     YL
        STA     YL
        LDA     UH
        ADC     YH
        STA     YH
        BCH     ex1
ex3:    INC     X
        PSH     Y
        SJP     term
        POP     U
        BCR     ex9
        LDA     UL              ; Y = U - Y
        SEC
        SBC     YL
        STA     YL
        LDA     UH
        SBC     YH
        STA     YH
        BCH     ex1
ex4:    INC     X
        PSH     Y
        SJP     term
        POP     U
        BCR     ex9
        stum    ta              ; Y = U & Y
        LDA     YL
        AND     (ta)
        STA     YL
        LDA     YH
        AND     (ta+1)
        STA     YH
        BCH     ex1
ex5:    INC     X
        PSH     Y
        SJP     term
        POP     U
        BCR     ex9
        stum    ta              ; Y = U | Y
        LDA     YL
        ORA     (ta)
        STA     YL
        LDA     YH
        ORA     (ta+1)
        STA     YH
        BCH     ex1

term:   SJP     unary
        BCR     tm9
tm1:    SJP     skipbl
        CPI     A,#'*
        BZS     tm2
        CPI     A,#'/
        BZS     tm3
        SEC
tm9:    RTN
tm2:    INC     X
        PSH     Y
        SJP     unary
        POP     U
        BCR     tm9
        SJP     mul16
        BCH     tm1
tm3:    INC     X
        PSH     Y
        SJP     unary
        POP     U
        BCR     tm9
        SJP     div16
        BCH     tm1

unary:  SJP     skipbl
        CPI     A,#'-
        BZS     un1
        CPI     A,#'+
        BZS     un2
        CPI     A,#'<
        BZS     un3
        CPI     A,#'>
        BZS     un4
        JMP     primary
un2:    INC     X
        BCH     unary
un1:    INC     X
        SJP     unary
        BCR     un9
        LDI     A,#0            ; Y = -Y
        SEC
        SBC     YL
        STA     YL
        LDI     A,#0
        SBC     YH
        STA     YH
        SEC
un9:    RTN
un3:    INC     X
        SJP     unary
        BCR     un9
        LDI     YH,#0
        SEC
        RTN
un4:    INC     X
        SJP     unary
        BCR     un9
        LDA     YH
        STA     YL
        LDI     YH,#0
        SEC
        RTN

primary: SJP    skipbl
        CPI     A,#0x28
        BZS     pr_par
        CPI     A,#'.
        BZS     pr_loc
        CPI     A,#0x24
        BZS     pr_loc
        CPI     A,#0x27
        BZS     pr_chr
        CPI     A,#'0
        BCR     pr_sym
        CPI     A,#'9+1
        BCS     pr_sym
        JMP     number
pr_sym: SJP     isid1
        BCR     pr_bad
        SJP     getid
        SJP     lookup
        BCR     pr_und
        LDI     A,#SYMLEN+1
        ADR     Y
        LIN     Y
        STA     (tc)
        LDA     (Y)
        STA     YH
        LDA     (tc)
        STA     YL
        SEC
        RTN
pr_und: LDI     A,#1
        STA     (undf)
        LDA     (pass)
        CPI     A,#2
        BZR     pu1
        LDI     A,#'U
        SJP     seterr
pu1:    LDI     YH,#0
        LDI     YL,#0
        SEC
        RTN
pr_par: INC     X
        SJP     expr
        BCR     pr_bad
        SJP     skipbl
        CPI     A,#0x29
        BZR     pr_bad
        INC     X
        SEC
        RTN
pr_loc: INC     X
        ldym    loc
        SEC
        RTN
pr_chr: INC     X               ; 'c or 'c'
        LDA     (X)
        BZS     pr_bad
        INC     X
        STA     YL
        LDI     YH,#0
        LDA     (X)
        CPI     A,#0x27
        BZR     pc1a
        INC     X
pc1a:   SEC
        RTN
pr_bad: REC
        RTN

; NUMBER: decimal, 0x hex, or hex ended by H.
number: stxm    nstart
nm1:    LDA     (X)
        SJP     isidc
        BCR     nm2
        INC     X
        BCH     nm1
nm2:    stxm    nend
        stxm    nend2
        LDI     A,#10
        STA     (base)
        ldxm    nstart
        LDA     (X)
        CPI     A,#'0
        BZR     nm3
        INC     X
        LDA     (X)
        SJP     toupr
        CPI     A,#'X
        BZR     nm3
        INC     X
        stxm    nstart
        LDI     A,#16
        STA     (base)
        BCH     nm4
nm3:    ldxm    nend
        DEC     X
        LDA     (X)
        SJP     toupr
        CPI     A,#'H
        BZR     nm4
        stxm    nend
        LDI     A,#16
        STA     (base)
nm4:    LDI     YH,#0
        LDI     YL,#0
        ldxm    nstart
nm5:    LDA     XL
        CPA     (nend)
        BZR     nm6
        LDA     XH
        CPA     (nend+1)
        BZS     nm9
nm6:    LDA     (X)
        INC     X
        SJP     toupr
        CPI     A,#'A
        BCS     nm7
        SEC
        SBI     A,#'0
        BCH     nm8
nm7:    SEC
        SBI     A,#'A-10
nm8:    CPA     (base)
        BCS     nmbad
        STA     (ndig)
        LDI     UH,#0
        LDA     (base)
        STA     UL
        SJP     mul16           ; Y = base * Y + digit
        LDA     YL
        REC
        ADC     (ndig)
        STA     YL
        LDA     YH
        ADI     A,#0
        STA     YH
        BCH     nm5
nm9:    ldxm    nend2
        SEC
        RTN
nmbad:  ldxm    nend2
        REC
        RTN

; MUL16: Y = U * Y. Keeps X.
mul16:  stum    m_a
        stym    m_b
        LDI     A,#0
        STA     (m_r)
        STA     (m_r+1)
        LDI     A,#16
        STA     (m_n)
mu1:    LDA     (m_r)
        SHL
        STA     (m_r)
        LDA     (m_r+1)
        ROL
        STA     (m_r+1)
        LDA     (m_a)
        SHL
        STA     (m_a)
        LDA     (m_a+1)
        ROL
        STA     (m_a+1)
        BCR     mu2
        LDA     (m_r)
        REC
        ADC     (m_b)
        STA     (m_r)
        LDA     (m_r+1)
        ADC     (m_b+1)
        STA     (m_r+1)
mu2:    LDA     (m_n)
        DEC     A
        STA     (m_n)
        BZR     mu1
        ldym    m_r
        RTN

; DIV16: Y = U / Y. Keeps X.
div16:  stum    m_a
        stym    m_b
        LDI     A,#0
        STA     (m_r)
        STA     (m_r+1)
        LDI     A,#16
        STA     (m_n)
dv1:    LDA     (m_a)
        SHL
        STA     (m_a)
        LDA     (m_a+1)
        ROL
        STA     (m_a+1)
        LDA     (m_r)
        ROL
        STA     (m_r)
        LDA     (m_r+1)
        ROL
        STA     (m_r+1)
        LDA     (m_r)
        SEC
        SBC     (m_b)
        STA     (tc)
        LDA     (m_r+1)
        SBC     (m_b+1)
        BCR     dv2
        STA     (m_r+1)
        LDA     (tc)
        STA     (m_r)
        LDA     (m_a)
        ORI     A,#1
        STA     (m_a)
dv2:    LDA     (m_n)
        DEC     A
        STA     (m_n)
        BZR     dv1
        ldym    m_a
        RTN

        .include "lib.inc"
AS_TAB  =       1               ; the forms of the instructions too
        .include "distab.inc"

; The directives: 6 characters, the routine.
dirtab: .ascii  "ORG   "
        .dw     d_org
        .ascii  "EQU   "
        .dw     d_equ
        .ascii  "DB    "
        .dw     d_db
        .ascii  "BYTE  "
        .dw     d_db
        .ascii  "ASCII "
        .dw     d_asc
        .ascii  "DW    "
        .dw     d_dw
        .ascii  "WORD  "
        .dw     d_dw
        .ascii  "DS    "
        .dw     d_ds
        .ascii  "BLKB  "
        .dw     d_ds
        .ascii  "END   "
        .dw     d_end
        .ascii  "AREA  "
        .dw     d_ign
        .ascii  "TITLE "
        .dw     d_ign
        .ascii  "MODULE"
        .dw     d_ign
        .ascii  "SBTTL "
        .dw     d_ign
        .db     0

t_asm:  .ascii  "ASM"
t_hex:  .ascii  "HEX"
t_prn:  .ascii  "PRN"
m_sign: .ascii  "CP/M-5801 ASSEMBLER VERS 1.0"
        .db     CR,LF
        .ascii  "$"
m_errs: .ascii  " ERROR(S)"
        .db     CR,LF
        .ascii  "$"
m_end:  .ascii  "END OF ASSEMBLY"
        .db     CR,LF
        .ascii  "$"
m_nosrc: .ascii "NO SOURCE FILE"
        .db     CR,LF
        .ascii  "$"
m_nodir: .ascii "NO DIRECTORY SPACE"
        .db     CR,LF
        .ascii  "$"
m_wrerr: .ascii "DISK FULL"
        .db     CR,LF
        .ascii  "$"
m_symov: .ascii "SYMBOL TABLE OVERFLOW"
        .db     CR,LF
        .ascii  "$"
m_heof: .ascii  ":00000001FF"
        .db     CR,LF,0

pass:   .db     0
ended:  .db     0
sdrv:   .db     0
hdrv:   .db     0
pdrv:   .db     0
seof:   .db     0
ipos:   .db     0
hpos:   .db     0
ppos:   .db     0
hcnt:   .db     0
hsum:   .db     0
hix:    .db     0
hb:     .db     0
lb:     .db     0
lc:     .db     0
lcon:   .db     0
tc:     .db     0
eb:     .db     0
eb2:    .db     0
lnn:    .db     0
cnt:    .db     0
errc:   .db     0
obn:    .db     0
lflag:  .db     0
haslab: .db     0
deq:    .db     0
undf:   .db     0
q:      .db     0
mnidx:  .db     0
fl:     .db     0
opc:    .db     0
fc:     .db     0
nv:     .db     0
base:   .db     0
ndig:   .db     0
m_n:    .db     0
memtop: .db     0
loc:    .dw     0               ; (these are low byte first)
lnloc:  .dw     0
val:    .dw     0
nerr:   .dw     0
hstart: .dw     0
symend: .dw     0
opx:    .dw     0
ent:    .dw     0
fs:     .dw     0
fp:     .dw     0
v0:     .dw     0
v1:     .dw     0
ta:     .dw     0
nstart: .dw     0
nend:   .dw     0
nend2:  .dw     0
m_a:    .dw     0
m_b:    .dw     0
m_r:    .dw     0
sname:  .ds     SYMLEN
lname:  .ds     SYMLEN
oname:  .ds     4
obuf:   .ds     4
hrec:   .ds     16
sfcb:   .ds     36
hfcb:   .ds     36
pfcb:   .ds     36
lbuf:   .ds     LMAX+1
ibuf:   .ds     128
hbuf:   .ds     128
pbuf:   .ds     128
        .ds     128
stktop:
symtab:
