; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; PIP: copy files and devices, for CP/M-5801. A new LH5801 program with
; the main commands of the CP/M 2.2 PIP:
;
;   PIP d:=afn              copy files to another drive ("COPYING -")
;   PIP d:new.typ=old.typ   copy a file (d: alone keeps the name)
;   PIP new=a,b,c           join files (as text: each ends at ^Z)
;   PIP LST:=file           print a file; also CON: and PUN:
;   PIP file=CON:           type a file; ends with ^Z. Also RDR:,
;                           NUL: (40 nulls) and EOF: (a ^Z)
;   PIP                     ask for commands after '*', until an
;                           empty line
;
; A copy goes to NAME.$$$, which takes the name of the destination at
; the end, so that a file can be copied onto itself. Options in
; [brackets] are read and ignored.

        .title  pip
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

        .macro  pmsg m
        ld_y    m
        SJP     pstr
        .endm

        .macro  ldxm v                  ; X = 16-bit (v)
        LDA     (v)
        STA     XL
        LDA     (v+1)
        STA     XH
        .endm

        .macro  stxm v                  ; (v) = X; changes A
        LDA     XL
        STA     (v)
        LDA     XH
        STA     (v+1)
        .endm

; kinds of a name
K_FILE  =       0               ; a file
K_DRIVE =       1               ; "d:" alone
K_CON   =       2               ; devices, in the order of devtab
K_LST   =       3
K_PUN   =       4
K_RDR   =       5
K_NUL   =       6
K_EOF   =       7
K_PRN   =       8

MAXSRC  =       8               ; sources in one command
FCBSZ   =       36

start:  LDX     S
        LDA     XH
        STA     (oldsp)
        LDA     XL
        STA     (oldsp+1)
        LDI     S,#stktop-1
        bdos    DRV_GET
        STA     (curdsk)
        LDI     A,#0
        STA     (inter)
        ; the command tail, if any, is the only command
        LDA     (BUFF)
        BZS     ask
        STA     UL              ; copy it, zero ended
        ld_x    BUFF+1
        ld_y    line
tail1:  LDA     (X)
        STA     (Y)
        INC     X
        INC     Y
        DEC     UL
        BZR     tail1
        LDI     A,#0
        STA     (Y)
        SJP     command
        JMP     finis

ask:    ; interactive: "*" and a line, until an empty line
        LDI     A,#1
        STA     (inter)
ask1:   SJP     crlf
        LDI     A,#'*
        SJP     putc
        LDI     A,#126
        STA     (ibuf)
        ld_y    ibuf
        bdos    C_READSTR
        LDA     (ibuf+1)
        BZS     finis
        STA     UL              ; upper case, zero ended
        ld_x    ibuf+2
        ld_y    line
ask2:   LDA     (X)
        CPI     A,#'a
        BCR     ask3
        CPI     A,#'z+1
        BCS     ask3
        ANI     A,#0x5F
ask3:   STA     (Y)
        INC     X
        INC     Y
        DEC     UL
        BZR     ask2
        LDI     A,#0
        STA     (Y)
        SJP     crlf
        SJP     command
        BCH     ask1

finis:  LDA     (curdsk)
        STA     YL
        bdos    DRV_SET
        ld_y    BUFF
        bdos    F_DMAOFF
        LDA     (oldsp)
        STA     XH
        LDA     (oldsp+1)
        STA     XL
        STX     S
        RTN

;-------------------------------------------------------------------------
; COMMAND: do the command in line. An error comes back here too.

command:
        LDX     S               ; for the errors
        stxm    cmdsp
        LDI     A,#0
        STA     (outopen)
        ld_x    line
        ; the destination
        ld_y    dfcb
        SJP     pname
        STA     (dkind)
        LDA     (wild)
        STA     (dwild)
        SJP     skipbl
        LDA     (X)
        CPI     A,#'=
        BZS     cmd1
        CPI     A,#0x5F         ; left arrow
        jnz     badfmt
cmd1:   INC     X
        ; the sources
        LDI     A,#0
        STA     (nsrc)
        STA     (swild)
        STA     (text)
        ld_y    sfcbs
        stxm    lp
cmd2:   ldxm    lp
        LDA     (nsrc)
        CPI     A,#MAXSRC
        jz      badfmt
        PSH     Y
        SJP     pname
        POP     Y
        STA     (tmp)
        stxm    lp
        ld_x    skinds          ; skinds[nsrc] = kind
        LDA     (nsrc)
        ADR     X
        LDA     (tmp)
        STA     (X)
        CPI     A,#K_FILE
        BZS     cmd2a
        CPI     A,#K_DRIVE
        jz      badfmt
        LDI     A,#1            ; a device: text
        STA     (text)
cmd2a:  LDA     (wild)
        BZS     cmd2b
        STA     (swild)
cmd2b:  LDA     (nsrc)
        INC     A
        STA     (nsrc)
        LDA     YL              ; next FCB
        REC
        ADI     A,#FCBSZ
        STA     YL
        LDA     YH
        ADI     A,#0
        STA     YH
        ldxm    lp
        SJP     skipbl
        LDA     (X)
        CPI     A,#'[           ; options: ignored
        BZR     cmd3
cmd2c:  INC     X
        LDA     (X)
        jz      badfmt
        CPI     A,#']
        BZR     cmd2c
        INC     X
        SJP     skipbl
        LDA     (X)
cmd3:   CPI     A,#',
        BZR     cmd4
        INC     X
        stxm    lp
        JMP     cmd2
cmd4:   CPI     A,#0
        jnz     badfmt

        ; wild cards: "d:=afn"
        LDA     (swild)
        BZS     cmd5
        LDA     (nsrc)
        CPI     A,#1
        jnz     badfmt
        LDA     (dkind)
        CPI     A,#K_DRIVE
        jnz     badfmt
        JMP     wildcp
cmd5:   LDA     (dwild)
        jnz     badfmt
        LDA     (dkind)
        CPI     A,#K_DRIVE
        BZR     cmd6
        ; "d:=file": the name of the source
        LDA     (nsrc)
        CPI     A,#1
        jnz     badfmt
        LDA     (skinds)
        jnz     badfmt
        ld_x    sfcbs+1
        ld_y    dfcb+1
        LDI     UL,#10
cmd5a:  LDA     (X)
        STA     (Y)
        INC     X
        INC     Y
        LOP     .+2-cmd5a
        LDI     A,#K_FILE
        STA     (dkind)
cmd6:   LDA     (nsrc)          ; several sources: text
        CPI     A,#1
        BZS     cmd7
        LDI     A,#1
        STA     (text)
cmd7:   LDA     (dkind)
        CPI     A,#K_FILE
        BZS     cmd8
        LDI     A,#1            ; to a device: text
        STA     (text)
        CPI     A,#K_RDR
        BCR     cmd8
        JMP     badfmt          ; RDR: NUL: EOF: are no destinations
cmd8:   SJP     openout
        LDI     A,#0
        STA     (isrc)
        ld_x    sfcbs
        stxm    lp
cmd9:   ld_x    skinds
        LDA     (isrc)
        ADR     X
        LDA     (X)
        STA     (skind)
        ldxm    lp
        SJP     copyin
        ldxm    lp
        LDI     A,#FCBSZ
        ADR     X
        stxm    lp
        LDA     (isrc)
        INC     A
        STA     (isrc)
        ld_y    nsrc
        CPA     (Y)
        BZR     cmd9
        SJP     closeout
        RTN

;-------------------------------------------------------------------------
; PIP d:=afn

wildcp: ; collect the names: extent 0 of each file
        LDA     (sfcbs)
        BZR     wc0
        LDA     (curdsk)
        INC     A
        STA     (sfcbs)
wc0:    LDI     A,#0
        STA     (sfcbs+12)
        STA     (ntab)
        ld_y    BUFF
        bdos    F_DMAOFF
        ld_x    table
        stxm    tp
        ld_y    sfcbs
        bdos    F_SFIRST
wc1:    CPI     A,#0xFF
        BZS     wc2
        SHL                     ; X = BUFF + 32*A + 1
        SHL
        SHL
        SHL
        SHL
        ld_x    BUFF+1
        ADR     X
        LDA     (tp)
        STA     YL
        LDA     (tp+1)
        STA     YH
        LDI     UL,#10
wc1a:   LDA     (X)
        ANI     A,#0x7F
        STA     (Y)
        INC     X
        INC     Y
        LOP     .+2-wc1a
        LDA     YL
        STA     (tp)
        LDA     YH
        STA     (tp+1)
        LDA     (ntab)
        INC     A
        STA     (ntab)
        ld_y    sfcbs
        bdos    F_SNEXT
        BCH     wc1
wc2:    LDA     (ntab)
        BZR     wc3
        ld_x    sfcbs
        JMP     nofile
wc3:    pmsg    m_copying
        ld_x    table
        stxm    tp
        ; the drive of the destination
        LDA     (dfcb)
        BZR     wc4
        LDA     (curdsk)
        INC     A
        STA     (dfcb)
wc4:    ; source and destination names
        ldxm    tp
        ld_y    sfcbs+1
        LDI     UL,#10
wc4a:   LDA     (X)
        STA     (Y)
        INC     X
        INC     Y
        LOP     .+2-wc4a
        ldxm    tp
        ld_y    dfcb+1
        LDI     UL,#10
wc4b:   LDA     (X)
        STA     (Y)
        INC     X
        INC     Y
        LOP     .+2-wc4b
        stxm    tp
        SJP     crlf
        ld_x    sfcbs+1
        SJP     prnam1
        LDI     A,#K_FILE
        STA     (dkind)
        STA     (skind)
        STA     (text)
        SJP     openout
        ld_x    sfcbs
        SJP     copyin
        SJP     closeout
        LDA     (ntab)
        DEC     A
        STA     (ntab)
        BZR     wc4
        JMP     crlf

;-------------------------------------------------------------------------
; The destination

; OPENOUT: open the destination dfcb, of kind dkind. A file is written
; as NAME.$$$ in tfcb.
openout:
        LDI     A,#0
        STA     (optr)
        LDA     (dkind)
        CPI     A,#K_FILE
        BZS     oo1
        RTN
oo1:    ld_x    dfcb            ; tfcb = dfcb with the type $$$
        ld_y    tfcb
        LDI     UL,#8
oo2:    LDA     (X)
        STA     (Y)
        INC     X
        INC     Y
        LOP     .+2-oo2
        LDI     A,#'$
        STA     (Y)
        INC     Y
        STA     (Y)
        INC     Y
        STA     (Y)
        INC     Y
        LDI     A,#0
        LDI     UL,#23
oo3:    STA     (Y)
        INC     Y
        LOP     .+2-oo3
        ld_y    tfcb
        bdos    F_DELETE
        ld_y    tfcb
        bdos    F_MAKE
        CPI     A,#0xFF
        BZR     oo4
        pmsg    m_nodir
        JMP     abort
oo4:    LDI     A,#1
        STA     (outopen)
        RTN

; PUTB: write A to the destination.
putb:   STA     (ch)
        LDA     (dkind)
        CPI     A,#K_FILE
        BZS     pb2
        CPI     A,#K_CON
        BZR     pb1
        LDA     (ch)
        JMP     putc
pb1:    LDA     (ch)
        STA     YL
        LDA     (dkind)
        CPI     A,#K_PUN
        BZS     pb1a
        bdos    L_WRITE         ; LST: PRN:
        RTN
pb1a:   bdos    4               ; punch
        RTN
pb2:    ld_x    obuf
        LDA     (optr)
        ADR     X
        LDA     (ch)
        STA     (X)
        LDA     (optr)
        INC     A
        STA     (optr)
        CPI     A,#128
        BZR     pb3
        LDI     A,#0
        STA     (optr)
        ld_y    obuf
        SJP     putrec
pb3:    RTN

; PUTREC: write the record at Y to the destination file.
putrec: bdos    F_DMAOFF
        ld_y    tfcb
        bdos    F_WRITE
        CPI     A,#0
        BZS     pr1
        pmsg    m_wrerr
        JMP     abort
pr1:    RTN

; CLOSEOUT: finish the destination.
closeout:
        LDA     (dkind)
        CPI     A,#K_FILE
        BZS     co1
        RTN
co1:    LDA     (text)
        BZS     co3
        ; text: a ^Z, and ^Z to the end of the record
        LDI     A,#EOF
        SJP     putb
        LDA     (optr)
        BZS     co3
co2:    LDI     A,#EOF
        SJP     putb
        LDA     (optr)
        BZR     co2
co3:    ld_y    tfcb
        bdos    F_CLOSE
        CPI     A,#0xFF
        BZR     co4
        pmsg    m_wrerr
        JMP     abort
co4:    LDI     A,#0
        STA     (outopen)
        ; the old file goes, NAME.$$$ takes its name
        ld_y    dfcb
        bdos    F_DELETE
        ld_x    tfcb
        ld_y    rfcb
        LDI     UL,#15
co5:    LDA     (X)
        STA     (Y)
        INC     X
        INC     Y
        LOP     .+2-co5
        ld_x    dfcb
        LDI     UL,#15
co6:    LDA     (X)
        STA     (Y)
        INC     X
        INC     Y
        LOP     .+2-co6
        ld_y    rfcb
        bdos    F_RENAME
        RTN

;-------------------------------------------------------------------------
; The sources

; COPYIN: copy the source at X (an FCB), of kind skind.
copyin: stxm    sp_
        LDA     (skind)
        CPI     A,#K_FILE
        BZS     ci_file
        CPI     A,#K_CON
        BZS     ci_con
        CPI     A,#K_RDR
        BZS     ci_rdr
        CPI     A,#K_NUL
        BZS     ci_nul
        CPI     A,#K_EOF
        BZS     ci_eof
        JMP     badfmt          ; LST: PUN: PRN: are no sources

ci_con: LDI     UL,#C_READ      ; the console until ^Z, LF after CR
        SJP     BDOSV
        CPI     A,#EOF
        BZS     ci_end
        SJP     putb
        LDA     (ch)
        CPI     A,#CR
        BZR     ci_con
        LDI     A,#LF
        SJP     putb
        LDI     A,#LF           ; and on the screen
        SJP     putc
        BCH     ci_con
ci_end: RTN

ci_rdr: bdos    3               ; the reader until ^Z
        CPI     A,#EOF
        BZS     ci_end
        SJP     putb
        BCH     ci_rdr

ci_nul: LDI     A,#40
        STA     (cnt)
ci_n1:  LDI     A,#0
        SJP     putb
        LDA     (cnt)
        DEC     A
        STA     (cnt)
        BZR     ci_n1
        RTN

ci_eof: LDI     A,#EOF
        JMP     putb

ci_file:
        LDI     A,#12           ; EX S1 S2 RC = 0
        ADR     X
        LDI     A,#0
        STA     (X)
        INC     X
        STA     (X)
        INC     X
        STA     (X)
        INC     X
        STA     (X)
        ldxm    sp_             ; CR = 0, open
        LDI     A,#32
        ADR     X
        LDI     A,#0
        STA     (X)
        ldxm    sp_
        LDA     XL
        STA     YL
        LDA     XH
        STA     YH
        bdos    F_OPEN
        CPI     A,#0xFF
        BZR     cf1
        ldxm    sp_
        JMP     nofile
cf1:    ld_y    ibufr           ; read a record
        bdos    F_DMAOFF
        ldxm    sp_
        LDA     XL
        STA     YL
        LDA     XH
        STA     YH
        bdos    F_READ
        CPI     A,#0
        BZR     cf4             ; end of file
        LDA     (text)
        BZR     cf2
        ld_y    ibufr           ; binary: the whole record
        SJP     putrec
        BCH     cf1
cf2:    ld_x    ibufr           ; text: up to ^Z
        LDI     A,#128
        STA     (cnt)
cf3:    LDA     (X)
        INC     X
        CPI     A,#EOF
        BZS     cf4
        PSH     X
        SJP     putb
        POP     X
        LDA     (cnt)
        DEC     A
        STA     (cnt)
        BZR     cf3
        BCH     cf1
cf4:    RTN

;-------------------------------------------------------------------------
; Errors

badfmt: pmsg    m_badfmt
        BCH     abort

; NOFILE: "NO FILE: d:NAME.TYP" for the FCB at X.
nofile: PSH     X
        pmsg    m_nofile
        POP     X
        SJP     prname

; ABORT: drop the command (and the NAME.$$$ file).
abort:  SJP     crlf
        LDA     (outopen)
        BZS     ab1
        ld_y    tfcb
        bdos    F_CLOSE
        ld_y    tfcb
        bdos    F_DELETE
ab1:    LDI     A,#0
        STA     (outopen)
        ldxm    cmdsp
        STX     S
        RTN                     ; out of COMMAND

;-------------------------------------------------------------------------
; Names

; PNAME: read a name at X into the FCB at Y. Returns its kind in A,
; (wild) = 1 if it has ? or *. X moves past it.
pname:  LDI     A,#0
        STA     (wild)
        PSH     Y               ; clear the FCB
        LDI     A,#0
        STA     (Y)
        INC     Y
        LDI     A,#0x20
        LDI     UL,#10
pn0:    STA     (Y)
        INC     Y
        LOP     .+2-pn0
        LDI     A,#0
        LDI     UL,#23
pn0a:   STA     (Y)
        INC     Y
        LOP     .+2-pn0a
        POP     Y
        SJP     skipbl
        ; a device?
        PSH     Y
        ld_y    devtab
        LDI     A,#K_CON
        STA     (tmp)
pn1:    PSH     Y
        SJP     match4
        POP     Y
        BZS     pn1a
        LDA     YL
        REC
        ADI     A,#4
        STA     YL
        LDA     YH
        ADI     A,#0
        STA     YH
        LDA     (tmp)
        INC     A
        STA     (tmp)
        CPI     A,#K_PRN+1
        BZR     pn1
        POP     Y
        BCH     pn2
pn1a:   POP     Y
        LDA     (tmp)
        CPI     A,#K_PRN
        BZR     pn1b
        LDI     A,#K_LST
pn1b:   RTN
pn2:    ; a drive?
        INC     X
        LDA     (X)
        DEC     X
        CPI     A,#':
        BZR     pn3
        LDA     (X)
        SEC
        SBI     A,#'A-1
        STA     (Y)
        INC     X
        INC     X
pn3:    ; the name
        PSH     Y
        INC     Y
        LDI     UH,#8
        SJP     pfield
        LDA     (X)
        CPI     A,#'.
        BZR     pn4
        INC     X
        LDI     UH,#3
        SJP     pfield
        POP     Y
        BCH     pn5
pn4:    POP     Y
pn5:    PSH     Y               ; a name or a drive alone?
        INC     Y
        LDA     (Y)
        POP     Y
        CPI     A,#0x20
        BZR     pn6
        PSH     Y
        LDA     YL
        REC
        ADI     A,#9
        STA     YL
        LDA     YH
        ADI     A,#0
        STA     YH
        LDA     (Y)
        POP     Y
        CPI     A,#0x20
        BZR     pn6
        LDI     A,#K_DRIVE
        RTN
pn6:    LDI     A,#K_FILE
        RTN

; PFIELD: read up to UH characters at X into Y (a field of UH bytes,
; blank). '*' fills the rest with '?'. Y moves past the field.
pfield: SJP     delim
        BZS     pf4
        CPI     A,#'*
        BZS     pf2
        CPI     A,#'?
        BZR     pf1
        LDI     A,#1
        STA     (wild)
        LDA     (X)
pf1:    STA     (Y)
        INC     X
        INC     Y
        DEC     UH
        BZR     pfield
        ; the rest of a long name is dropped
pf1a:   SJP     delim
        BZS     pf5
        INC     X
        BCH     pf1a
pf2:    INC     X               ; '*'
        LDI     A,#1
        STA     (wild)
pf3:    LDI     A,#'?
        STA     (Y)
        INC     Y
        DEC     UH
        BZR     pf3
        RTN
pf4:    INC     Y               ; skip the blanks left
        DEC     UH
        BZR     pf4
pf5:    RTN

; DELIM: A = (X); Z set if it ends a name.
delim:  LDA     (X)
        BZS     dl1
        CPI     A,#0x20
        BZS     dl1
        CPI     A,#'.
        BZS     dl1
        CPI     A,#',
        BZS     dl1
        CPI     A,#'=
        BZS     dl1
        CPI     A,#0x5F
        BZS     dl1
        CPI     A,#'[
        BZS     dl1
        CPI     A,#':
        BZS     dl1
        CPI     A,#';
dl1:    RTN

; SKIPBL: skip the blanks at X.
skipbl: LDA     (X)
        CPI     A,#0x20
        BZR     sb1
        INC     X
        BCH     skipbl
sb1:    RTN

; MATCH4: Z set if the 4 characters at Y are at X; then X is past them.
match4: PSH     X
        LDI     UL,#3
mt1:    LDA     (Y)
        CPA     (X)
        BZR     mt2
        INC     X
        INC     Y
        LOP     .+2-mt1
        POP     Y
        LDI     A,#0
        CPI     A,#0
        RTN
mt2:    POP     X
        LDI     A,#1
        CPI     A,#0
        RTN

; PRNAME: print the FCB at X as d:NAME.TYP.
prname: LDA     (X)
        BZR     prn1
        LDA     (curdsk)
        INC     A
prn1:   REC
        ADI     A,#'A-1
        SJP     putc
        LDI     A,#':
        SJP     putc
        INC     X
; PRNAM1: print the name at X as NAME.TYP.
prnam1: LDI     UL,#8
        SJP     prfld
        LDI     A,#'.
        SJP     putc
        LDI     UL,#3
prfld:  LDA     (X)
        INC     X
        ANI     A,#0x7F
        CPI     A,#0x20
        BZS     prf1
        SJP     putc
prf1:   DEC     UL
        BZR     prfld
        RTN

        .include "lib.inc"

;-------------------------------------------------------------------------

devtab: .ascii  "CON:LST:PUN:RDR:NUL:EOF:PRN:"

m_copying: .ascii "COPYING -$"
m_nofile: .ascii "NO FILE: $"
m_badfmt: .ascii "INVALID FORMAT$"
m_nodir: .ascii "NO DIRECTORY SPACE$"
m_wrerr: .ascii "DISK WRITE ERROR$"

oldsp:  .ds     2
cmdsp:  .ds     2
curdsk: .ds     1
inter:  .ds     1
outopen: .ds    1
dkind:  .ds     1
skind:  .ds     1
dwild:  .ds     1
swild:  .ds     1
wild:   .ds     1
text:   .ds     1
nsrc:   .ds     1
isrc:   .ds     1
ntab:   .ds     1
optr:   .ds     1
ch:     .ds     1
cnt:    .ds     1
tmp:    .ds     1
lp:     .ds     2
tp:     .ds     2
sp_:    .ds     2
skinds: .ds     MAXSRC
dfcb:   .ds     FCBSZ
tfcb:   .ds     FCBSZ
rfcb:   .ds     FCBSZ
sfcbs:  .ds     FCBSZ*MAXSRC
ibuf:   .ds     130
line:   .ds     130
obuf:   .ds     128
ibufr:  .ds     128

        .ds     96
stktop:

table:                          ; names for "d:=afn", 11 bytes each
