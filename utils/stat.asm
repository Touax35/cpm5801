; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; STAT: disk and file status, for CP/M-5801. A new LH5801 program with
; the commands and the output of the CP/M 2.2 STAT:
;
;   STAT                    space left on the logged-in drives
;   STAT d:                 space left on d:
;   STAT d:=R/O             make d: read-only until the next warm boot
;   STAT afn                size of the files, sorted by name
;   STAT afn $R/O | $R/W | $SYS | $DIR      set a file attribute
;   STAT DSK: | d:DSK:      drive characteristics
;   STAT USR: | d:USR:      active user, and the users with files
;   STAT DEV:               I/O byte assignments
;   STAT CON:=CRT: ...      assign a device in the I/O byte
;   STAT VAL:               this list

        .title  stat
        .include "cpm.inc"
        .include "util.inc"

        .area   CODE (ABS)
        .org    0x0100

        ; long conditional jumps
        .macro  jz      l
        BZR     .+5
        JMP     l
        .endm
        .macro  jnz     l
        BZS     .+5
        JMP     l
        .endm

        .macro  pmsg m                  ; print the '$' string m
        ld_y    m
        SJP     pstr
        .endm

        .macro  ldxm v                  ; X = 16-bit (v), low byte first
        LDA     (v)
        STA     XL
        LDA     (v+1)
        STA     XH
        .endm

        .macro  stxm v                  ; (v) = X, low byte first; changes A
        LDA     XL
        STA     (v)
        LDA     XH
        STA     (v+1)
        .endm

start:  LDX     S               ; keep the CCP stack
        LDA     XH
        STA     (oldsp)
        LDA     XL
        STA     (oldsp+1)
        LDI     S,#stktop-1
        bdos    DRV_GET
        STA     (curdsk)

        ; the command tail, zero ended
        ld_x    BUFF+1
skipsp: LDA     (X)
        CPI     A,#0x20
        BZR     tail1
        INC     X
        BCH     skipsp
tail1:  CPI     A,#0
        jz      allstat
        ld_y    k_val
        SJP     match
        jz      val
        ld_y    k_dev
        SJP     match
        jz      dev
        ld_y    k_dsk
        SJP     match
        jz      dskall
        ld_y    k_usr
        SJP     match
        BZR     tail2
        LDA     (curdsk)
        JMP     usr
tail2:  ; a device assignment: "XXX:="
        PSH     X
        INC     X
        INC     X
        INC     X
        LDA     (X)
        CPI     A,#':
        BZR     tail3
        INC     X
        LDA     (X)
        CPI     A,#'=
        BZR     tail3
        POP     X
        JMP     assign
tail3:  POP     X
        ; a drive: "d:"
        INC     X
        LDA     (X)
        DEC     X
        CPI     A,#':
        jnz     files
        LDA     (X)
        SEC
        SBI     A,#'A
        CPI     A,#16
        BCR     tail4
        JMP     files
tail4:  STA     (dsk)
        INC     X
        INC     X
        LDA     (X)
        BZR     tail5
        JMP     remain          ; "d:"
tail5:  ld_y    k_ro
        SJP     match
        jz      setro
        ld_y    k_dsk
        SJP     match
        BZR     tail6
        LDA     (dsk)
        SJP     dskchar
        JMP     finis
tail6:  ld_y    k_usr
        SJP     match
        jnz     files
        LDA     (dsk)
        JMP     usr

finis:  ; back to the drive of the CCP, and to the CCP
        LDA     (curdsk)
        SJP     select
        LDA     (oldsp)
        STA     XH
        LDA     (oldsp+1)
        STA     XL
        STX     S
        RTN

;-------------------------------------------------------------------------
; STAT: every logged-in drive, "A: R/W, Space: 241k"

allstat:
        bdos    DRV_LOGINVEC
        stxm    logv
        bdos    DRV_ROVEC
        stxm    rov
        LDI     A,#0
        STA     (dsk)
all1:   LDA     (rov+1)         ; C = R/O bit of dsk
        SHR
        STA     (rov+1)
        LDA     (rov)
        ROR
        STA     (rov)
        LDI     A,#0
        ROL
        STA     (isro)
        LDA     (logv+1)        ; C = login bit of dsk
        SHR
        STA     (logv+1)
        LDA     (logv)
        ROR
        STA     (logv)
        BCR     all3
        LDA     (dsk)
        SJP     select
        LDA     (dsk)
        SJP     pdrive
        SJP     blank
        ld_y    m_rw
        LDA     (isro)
        BZS     all2
        ld_y    m_ro
all2:   SJP     pstr
        pmsg    m_space
        SJP     freek
        SJP     pdecn
        LDI     A,#'k
        SJP     putc
        SJP     crlf
all3:   LDA     (dsk)
        INC     A
        STA     (dsk)
        CPI     A,#16
        BZR     all1
        JMP     finis

;-------------------------------------------------------------------------
; STAT d:, "Bytes Remaining On d: 241k"

remain: LDA     (dsk)
        SJP     select
        SJP     premain
        JMP     finis

premain:
        pmsg    m_remain
        LDA     (dsk)
        SJP     pdrive
        SJP     blank
        SJP     freek
        SJP     pdecn
        LDI     A,#'k
        SJP     putc
        JMP     crlf

; STAT d:=R/O
setro:  LDA     (dsk)
        SJP     select
        bdos    DRV_SETRO
        JMP     finis

;-------------------------------------------------------------------------
; STAT DSK: and d:DSK:

dskall: bdos    DRV_LOGINVEC
        stxm    logv
        LDI     A,#0
        STA     (dsk)
dska1:  LDA     (logv+1)
        SHR
        STA     (logv+1)
        LDA     (logv)
        ROR
        STA     (logv)
        BCR     dska2
        LDA     (dsk)
        SJP     dskchar
dska2:  LDA     (dsk)
        INC     A
        STA     (dsk)
        CPI     A,#16
        BZR     dska1
        JMP     finis

; DSKCHAR: the characteristics of drive A
dskchar:
        STA     (dsk)
        SJP     select
        SJP     getdpb
        pmsg    m_dsk0
        LDA     (dsk)
        SJP     pdrive
        pmsg    m_dsk1
        ; 128 byte record capacity: (DSM+1) << BSH, 24 bits
        SJP     blocks
        LDA     XL
        STA     (pd_v)
        LDA     XH
        STA     (pd_v+1)
        LDI     A,#0
        STA     (pd_v+2)
        LDA     (dpb_bsh)
        STA     (sh_n)
dsk24:  LDA     (pd_v)
        SHL
        STA     (pd_v)
        LDA     (pd_v+1)
        ROL
        STA     (pd_v+1)
        LDA     (pd_v+2)
        ROL
        STA     (pd_v+2)
        LDA     (sh_n)
        DEC     A
        STA     (sh_n)
        BZR     dsk24
        SJP     pdec24
        pmsg    m_dsk2
        ; kilobyte drive capacity: (DSM+1) << (BSH-3)
        SJP     blocks
        SJP     kbytes
        SJP     pdec
        pmsg    m_dsk3
        ; 32 byte directory entries: DRM+1
        ldxm    dpb_drm
        INC     X
        SJP     pdec
        pmsg    m_dsk4
        ; checked directory entries: CKS*4
        ldxm    dpb_cks
        LDA     XH              ; the high bit: not removable
        ANI     A,#0x7F
        STA     XH
        LDI     A,#2
        SJP     shlx
        SJP     pdec
        pmsg    m_dsk5
        ; records / extent: (EXM+1)*128
        LDA     (dpb_exm)
        INC     A
        STA     XL
        LDI     XH,#0
        LDI     A,#7
        SJP     shlx
        SJP     pdec
        pmsg    m_dsk6
        ; records / block: BLM+1
        LDA     (dpb_blm)
        INC     A
        STA     XL
        LDI     XH,#0
        SJP     pdec
        pmsg    m_dsk7
        ; sectors / track
        ldxm    dpb_spt
        SJP     pdec
        pmsg    m_dsk8
        ; reserved tracks
        ldxm    dpb_off
        SJP     pdec
        pmsg    m_dsk9
        RTN

;-------------------------------------------------------------------------
; STAT USR: and d:USR:, A = the drive

usr:    STA     (dsk)
        SJP     select
        pmsg    m_usr0
        LDI     YL,#0xFF
        bdos    F_USERNUM
        STA     XL
        LDI     XH,#0
        SJP     pdecn
        pmsg    m_usr1
        ; mark the users that own a directory entry
        ld_x    users
        LDI     A,#0
        LDI     UL,#15
usr1:   SIN     X
        LOP     .+2-usr1
        ld_x    sfcb            ; '?' in every byte: every entry
        LDI     A,#'?
        LDI     UL,#14
usr2:   SIN     X
        LOP     .+2-usr2
        ld_y    sfcb
        bdos    F_SFIRST
usr3:   CPI     A,#0xFF
        BZS     usr4
        SJP     entry           ; X = the entry
        LDA     (X)
        CPI     A,#16
        BCS     usr3a           ; empty (E5) or not a file
        ld_x    users
        ADR     X
        LDI     A,#1
        STA     (X)
usr3a:  ld_y    sfcb
        bdos    F_SNEXT
        BCH     usr3
usr4:   ld_x    users
        LDI     YL,#0
usr5:   LDA     (X)
        BZS     usr6
        SJP     blank
        PSH     X
        LDA     YL
        STA     XL
        LDI     XH,#0
        SJP     pdecn
        POP     X
usr6:   INC     X
        INC     YL
        LDA     YL
        CPI     A,#16
        BZR     usr5
        SJP     crlf
        JMP     finis

;-------------------------------------------------------------------------
; STAT VAL: and DEV:

val:    ld_y    m_val
        SJP     pstrz
        ld_x    devtab          ; the four lines of devices
        LDI     UH,#4
val1:   SJP     pdev            ; "CON:"
        pmsg    m_eq
        LDI     UL,#4
val2:   SJP     blank
        SJP     pdev
        DEC     UL
        BZR     val2
        SJP     crlf
        DEC     UH
        BZR     val1
        JMP     finis

dev:    ld_x    devtab
        LDA     (IOBYTE)
        STA     (iob)
        LDI     UH,#4
dev1:   SJP     pdev            ; "CON:"
        pmsg    m_is
        LDA     (iob)           ; the field of this device
        ANI     A,#3
        SHL
        SHL
        PSH     X               ; X + 4*field
        ADR     X
        SJP     pdev
        POP     X
        LDI     A,#16
        ADR     X
        SJP     crlf
        LDA     (iob)
        SHR
        SHR
        STA     (iob)
        DEC     UH
        BZR     dev1
        JMP     finis

; PDEV: print the 4 characters at X. Keeps X+4 in X.
pdev:   LDI     A,#4
        STA     (cnt)
pdev1:  LDA     (X)
        INC     X
        SJP     putc
        LDA     (cnt)
        DEC     A
        STA     (cnt)
        BZR     pdev1
        RTN

; STAT CON:=CRT:,LST:=LPT: (X = the tail)
assign: LDI     A,#0
        STA     (cnt)           ; logical device 0..3
        ld_y    devtab
asg1:   PSH     Y
        SJP     match4          ; "CON:" ?
        POP     Y
        BZS     asg2
        LDA     YL
        REC
        ADI     A,#20
        STA     YL
        LDA     YH
        ADI     A,#0
        STA     YH
        LDA     (cnt)
        INC     A
        STA     (cnt)
        CPI     A,#4
        BZR     asg1
        JMP     badasg
asg2:   LDA     (X)             ; skip the =
        CPI     A,#'=
        jnz     badasg
        INC     X
        LDI     A,#0
        STA     (pdev_n)        ; physical device 0..3
asg3:   LDA     YL              ; Y = next name of the line
        REC
        ADI     A,#4
        STA     YL
        LDA     YH
        ADI     A,#0
        STA     YH
        PSH     Y
        SJP     match4
        POP     Y
        BZS     asg4
        LDA     (pdev_n)
        INC     A
        STA     (pdev_n)
        CPI     A,#4
        BZR     asg3
        JMP     badasg
asg4:   ; IOBYTE: field cnt = pdev_n
        LDI     A,#3
        STA     (mask)
        LDA     (cnt)
        STA     UL
asg5:   LDA     UL
        BZS     asg6
        LDA     (mask)
        SHL
        SHL
        STA     (mask)
        LDA     (pdev_n)
        SHL
        SHL
        STA     (pdev_n)
        DEC     UL
        BCH     asg5
asg6:   LDA     (mask)
        EAI     #0xFF
        STA     (mask)
        LDA     (IOBYTE)
        ld_y    mask
        AND     (Y)
        ld_y    pdev_n
        ORA     (Y)
        STA     (IOBYTE)
        LDA     (X)             ; more: ",LST:=LPT:"
        CPI     A,#',
        jnz     finis
        INC     X
        JMP     assign
badasg: pmsg    m_badasg
        JMP     finis

; MATCH4: Z set if the 4 characters at Y are at X; then X is past them.
match4: PSH     X
        LDI     UL,#3
mt1:    LDA     (Y)
        CPA     (X)
        BZR     mt2
        INC     X
        INC     Y
        LOP     .+2-mt1
        POP     Y               ; drop the old X
        LDI     A,#0
        CPI     A,#0            ; Z
        RTN
mt2:    POP     X
        LDI     A,#1
        CPI     A,#0            ; not Z
        RTN

;-------------------------------------------------------------------------
; STAT afn [$R/O|$R/W|$SYS|$DIR]

files:  LDA     (FCB)           ; the drive, 1 = A:
        BZR     fil1
        LDA     (curdsk)
        INC     A
fil1:   STA     (fdrive)
        DEC     A
        STA     (dsk)
        SJP     select
        SJP     getdpb
        ; search every extent: copy the FCB, '?' in EX and S2
        ld_x    FCB
        ld_y    sfcb
        LDI     UL,#11
fil2:   LDA     (X)
        STA     (Y)
        INC     X
        INC     Y
        LOP     .+2-fil2
        LDI     A,#'?
        STA     (sfcb+12)
        STA     (sfcb+14)
        LDI     A,#0
        STA     (sfcb+13)
        STA     (sfcb+15)
        STA     (ntab)
        STA     (ntab+1)
        ld_y    BUFF
        bdos    F_DMAOFF
        ld_y    sfcb
        bdos    F_SFIRST
fil3:   CPI     A,#0xFF
        BZS     fil4
        SJP     entry
        SJP     addtab
        ld_y    sfcb
        bdos    F_SNEXT
        BCH     fil3
fil4:   LDA     (ntab)
        BZR     fil5
        pmsg    m_nofile
        JMP     finis
fil5:   LDA     (FCB2+1)        ; an option?
        CPI     A,#'$
        jz      setatt
        ; the table, sorted by name
        pmsg    m_head
        LDA     (ntab)
        STA     (cnt)
fil6:   SJP     findmin         ; X = the first entry not printed
        SJP     prow
        LDA     (cnt)
        DEC     A
        STA     (cnt)
        BZR     fil6
        SJP     premain
        JMP     finis

; ENTRY: X = BUFF + 32*A, the directory entry found by a search.
entry:  SHL
        SHL
        SHL
        SHL
        SHL
        ld_x    BUFF
        ADR     X
        RTN

; ADDTAB: add the directory entry at X to the table of files. An entry
; of the table: name (11 bytes, attributes kept), records (2), blocks
; (2), extents (1), printed flag (1): ESIZE bytes.
ESIZE   =       17
E_RECS  =       11
E_BLKS  =       13
E_EXTS  =       15
E_DONE  =       16

addtab: INC     X               ; the name
        stxm    ent
        ld_y    table
        LDA     (ntab)
        STA     (cnt2)
add1:   LDA     (cnt2)
        BZS     add3            ; not in the table: a new entry
        ldxm    ent
        SJP     cmpname
        BZS     add4            ; the same file
        LDA     YL
        REC
        ADI     A,#ESIZE
        STA     YL
        LDA     YH
        ADI     A,#0
        STA     YH
        LDA     (cnt2)
        DEC     A
        STA     (cnt2)
        BCH     add1
add3:   ldxm    ent             ; copy the name, clear the counts
        PSH     Y
        LDI     UL,#10
add3a:  LDA     (X)
        STA     (Y)
        INC     X
        INC     Y
        LOP     .+2-add3a
        LDI     A,#0
        LDI     UL,#5
add3b:  STA     (Y)
        INC     Y
        LOP     .+2-add3b
        POP     Y
        LDA     (ntab)
        INC     A
        STA     (ntab)
add4:   ; Y = the table entry, (ent) = the name in the directory entry
        ; records += (EX and EXM)*128 + RC
        ldxm    ent
        LDA     XL
        REC
        ADI     A,#11           ; EX
        STA     XL
        LDA     XH
        ADI     A,#0
        STA     XH
        LDA     (X)
        PSH     X
        ld_x    dpb_exm
        AND     (X)
        POP     X
        SHR                     ; *128: high byte A/2, low byte bit 0
        STA     (tmp+1)
        LDI     A,#0
        ROR
        STA     (tmp)
        INC     X
        INC     X
        INC     X               ; RC
        LDA     (X)
        REC
        ADC     (tmp)
        STA     (tmp)
        LDA     (tmp+1)
        ADI     A,#0
        STA     (tmp+1)
        PSH     X
        PSH     Y
        LDA     YL              ; X = table entry + E_RECS
        REC
        ADI     A,#E_RECS
        STA     XL
        LDA     YH
        ADI     A,#0
        STA     XH
        LDA     (tmp)
        REC
        ADC     (X)
        STA     (X)
        INC     X
        LDA     (tmp+1)
        ADC     (X)
        STA     (X)
        POP     Y
        POP     X
        ; blocks += allocation entries not zero
        INC     X               ; the allocation map
        LDI     A,#0
        STA     (tmp)
        LDA     (dpb_dsm+1)     ; 8-bit block numbers if DSM < 256
        BZR     add6
        LDI     UL,#15
add5:   LDA     (X)
        INC     X
        CPI     A,#0
        BZS     add5a
        LDA     (tmp)
        INC     A
        STA     (tmp)
add5a:  LOP     .+2-add5
        BCH     add7
add6:   LDI     UL,#7           ; 16-bit block numbers
add6a:  LDA     (X)
        INC     X
        ORA     (X)
        INC     X
        CPI     A,#0
        BZS     add6b
        LDA     (tmp)
        INC     A
        STA     (tmp)
add6b:  LOP     .+2-add6a
add7:   LDA     YL              ; X = table entry + E_BLKS
        REC
        ADI     A,#E_BLKS
        STA     XL
        LDA     YH
        ADI     A,#0
        STA     XH
        LDA     (tmp)
        REC
        ADC     (X)
        STA     (X)
        INC     X
        LDI     A,#0
        ADC     (X)
        STA     (X)
        INC     X               ; extents + 1
        LDA     (X)
        INC     A
        STA     (X)
        RTN

; CMPNAME: compare the 11-byte names at X and Y, without the attribute
; bits. Z set if equal; else C set if X > Y. Keeps Y.
cmpname:
        PSH     Y
        LDI     UL,#10
cmp1:   LDA     (Y)
        ANI     A,#0x7F
        STA     (tmp)
        LDA     (X)
        ANI     A,#0x7F
        CPA     (tmp)
        BZR     cmp2
        INC     X
        INC     Y
        LOP     .+2-cmp1
cmp2:   POP     Y
        RTN

; FINDMIN: X = the first entry by name that is not printed yet; it is
; marked printed.
findmin:
        LDI     A,#0
        STA     (best+1)        ; none yet
        ld_y    table
        LDA     (ntab)
        STA     (cnt2)
fm1:    PSH     Y               ; printed?
        LDA     YL
        REC
        ADI     A,#E_DONE
        STA     YL
        LDA     YH
        ADI     A,#0
        STA     YH
        LDA     (Y)
        POP     Y
        BZR     fm3
        LDA     (best+1)
        BZS     fm2
        ldxm    best            ; Y < best?
        SJP     cmpname
        BCR     fm3
fm2:    LDA     YL
        STA     (best)
        LDA     YH
        STA     (best+1)
fm3:    LDA     YL
        REC
        ADI     A,#ESIZE
        STA     YL
        LDA     YH
        ADI     A,#0
        STA     YH
        LDA     (cnt2)
        DEC     A
        STA     (cnt2)
        BZR     fm1
        ldxm    best
        PSH     X
        LDI     A,#E_DONE
        ADR     X
        LDI     A,#1
        STA     (X)
        POP     X
        RTN

; PROW: print the table entry at X:
; "   15     2k    1 R/W A:STAT.COM"
prow:   stxm    ent
        LDI     A,#E_RECS
        ADR     X
        LDA     (X)
        STA     (tmp)
        INC     X
        LDA     (X)
        STA     XH
        LDA     (tmp)
        STA     XL
        SJP     pdec
        SJP     blank
        ldxm    ent
        LDI     A,#E_BLKS
        ADR     X
        LDA     (X)
        STA     (tmp)
        INC     X
        LDA     (X)
        STA     XH
        LDA     (tmp)
        STA     XL
        SJP     kbytes
        SJP     pdec
        LDI     A,#'k
        SJP     putc
        ldxm    ent
        LDI     A,#E_EXTS
        ADR     X
        LDA     (X)
        STA     XL
        LDI     XH,#0
        SJP     pdec
        SJP     blank
        ldxm    ent
        LDI     A,#8            ; t1': read-only
        ADR     X
        LDA     (X)
        ld_y    m_rw
        SHL
        BCR     prow1
        ld_y    m_ro
prow1:  SJP     pstr
        SJP     blank
        ldxm    ent
        SJP     pname
        SJP     crlf
        RTN

; PNAME: print the name at X as d:NAME.TYP, in parentheses if it is a
; system file.
pname:  PSH     X
        LDI     A,#9            ; t2': system
        ADR     X
        LDA     (X)
        ANI     A,#0x80
        STA     (issys)
        POP     X
        BZS     pn1
        LDI     A,#'(
        SJP     putc
pn1:    LDA     (fdrive)
        DEC     A
        SJP     pdrive
        LDI     UL,#8
        SJP     pfield
        LDI     A,#'.
        SJP     putc
        LDI     UL,#3
        SJP     pfield
        LDA     (issys)
        BZS     pn2
        LDI     A,#')
        SJP     putc
pn2:    RTN

; PFIELD: print UL characters at X without the blanks; X moves past.
pfield: LDA     (X)
        INC     X
        ANI     A,#0x7F
        CPI     A,#0x20
        BZS     pf1
        SJP     putc
pf1:    DEC     UL
        BZR     pfield
        RTN

; SETATT: STAT afn $R/O, $R/W, $SYS, $DIR
setatt: ld_x    FCB2+2
        LDA     (X)
        CPI     A,#'R
        BZS     sa1
        CPI     A,#'S
        BZS     sa_sys
        CPI     A,#'D
        BZS     sa_dir
        JMP     badatt
sa1:    LDA     (FCB2+4)
        CPI     A,#'O
        BZS     sa_ro
        CPI     A,#'W
        BZS     sa_rw
badatt: pmsg    m_badatt
        JMP     finis
sa_ro:  LDI     A,#8
        LDI     UH,#0x80
        ld_y    m_ro
        BCH     sa2
sa_rw:  LDI     A,#8
        LDI     UH,#0
        ld_y    m_rw
        BCH     sa2
sa_sys: LDI     A,#9
        LDI     UH,#0x80
        ld_y    m_sys
        BCH     sa2
sa_dir: LDI     A,#9
        LDI     UH,#0
        ld_y    m_dir
sa2:    STA     (attpos)        ; the name byte of the attribute
        LDA     UH
        STA     (attval)
        LDA     YL
        STA     (attmsg)
        LDA     YH
        STA     (attmsg+1)
        LDA     (ntab)
        STA     (cnt)
        ld_x    table
sa3:    stxm    ent
        ; afcb: drive, the name with the new attribute, zeros
        ld_y    afcb
        LDA     (fdrive)
        STA     (Y)
        INC     Y
        LDI     UL,#10
sa4:    LDA     (X)
        STA     (Y)
        INC     X
        INC     Y
        LOP     .+2-sa4
        LDI     A,#0
        LDI     UL,#23
sa5:    STA     (Y)
        INC     Y
        LOP     .+2-sa5
        ld_x    afcb+1
        LDA     (attpos)
        ADR     X
        LDA     (X)
        ANI     A,#0x7F
        ld_y    attval
        ORA     (Y)
        STA     (X)
        ld_y    afcb
        bdos    F_ATTRIB
        ld_x    afcb+1          ; "A:STAT.COM set to R/O"
        SJP     pname
        pmsg    m_setto
        LDA     (attmsg)
        STA     YL
        LDA     (attmsg+1)
        STA     YH
        SJP     pstr
        SJP     crlf
        ldxm    ent
        LDI     A,#ESIZE
        ADR     X
        LDA     (cnt)
        DEC     A
        STA     (cnt)
        BZR     sa3
        JMP     finis

;-------------------------------------------------------------------------
; Helpers

; MATCH: Z set if the zero-ended string at Y is at X; then X is past it.
match:  PSH     X
mat1:   LDA     (Y)
        BZS     mat2
        CPA     (X)
        BZR     mat3
        INC     X
        INC     Y
        BCH     mat1
mat2:   POP     Y               ; drop the old X
        LDI     A,#0
        CPI     A,#0            ; Z
        RTN
mat3:   POP     X
        LDI     A,#1
        CPI     A,#0            ; not Z
        RTN

; SELECT: select drive A (0 = A:).
select: STA     YL
        bdos    DRV_SET
        RTN

; PDRIVE: print "d:" for drive A (0 = A:).
pdrive: REC
        ADI     A,#'A
        SJP     putc
        LDI     A,#':
        JMP     putc


; GETDPB: copy the DPB of the selected drive to dpb.
getdpb: bdos    DRV_DPB
        ld_y    dpb
        LDI     UL,#14
gd1:    LDA     (X)
        STA     (Y)
        INC     X
        INC     Y
        LOP     .+2-gd1
        RTN

; BLOCKS: X = DSM+1, the blocks of the drive.
blocks: ldxm    dpb_dsm
        INC     X
        RTN

; KBYTES: X = X blocks in kilobytes: X << (BSH-3).
kbytes: LDA     (dpb_bsh)
        SEC
        SBI     A,#3

; SHLX: X = X << A.
shlx:   STA     (sh_n)
shl1:   LDA     (sh_n)
        BZS     shl2
        DEC     A
        STA     (sh_n)
        LDA     XL
        SHL
        STA     XL
        LDA     XH
        ROL
        STA     XH
        BCH     shl1
shl2:   RTN

; FREEK: X = the kilobytes free on the selected drive.
freek:  SJP     getdpb
        bdos    DRV_ALLOCVEC    ; X = allocation vector
        PSH     X
        SJP     blocks
        stxm    nleft
        POP     X
        LDI     A,#0
        STA     (nfree)
        STA     (nfree+1)
fk0:    LDA     (X)
        INC     X
        STA     (fk_byte)
        LDI     A,#8
        STA     (fk_bit)
fk1:    LDA     (nleft)
        BZR     fk2
        LDA     (nleft+1)
        BZS     fk4
        DEC     A
        STA     (nleft+1)
fk2:    LDA     (nleft)
        DEC     A
        STA     (nleft)
        LDA     (fk_byte)
        SHL
        STA     (fk_byte)
        BCS     fk3             ; block in use
        LDA     (nfree)
        INC     A
        STA     (nfree)
        BZR     fk3
        LDA     (nfree+1)
        INC     A
        STA     (nfree+1)
fk3:    LDA     (fk_bit)
        DEC     A
        STA     (fk_bit)
        BZR     fk1
        BCH     fk0
fk4:    ldxm    nfree
        JMP     kbytes

        .include "lib.inc"

;-------------------------------------------------------------------------
; Messages and tables

k_val:  .ascii  "VAL:"
        .db     0
k_dev:  .ascii  "DEV:"
        .db     0
k_dsk:  .ascii  "DSK:"
        .db     0
k_usr:  .ascii  "USR:"
        .db     0
k_ro:   .ascii  "=R/O"
        .db     0

m_rw:   .ascii  "R/W$"
m_ro:   .ascii  "R/O$"
m_sys:  .ascii  "SYS$"
m_dir:  .ascii  "DIR$"
m_space: .ascii ", Space: $"
m_remain: .ascii "Bytes Remaining On $"
m_nofile: .ascii "File Not Found"
        .db     CR,LF
        .ascii  "$"
m_head: .ascii  " Recs  Bytes  Ext Acc"
        .db     CR,LF
        .ascii  "$"
m_setto: .ascii " set to $"
m_badatt: .ascii "Invalid File Indicator"
        .db     CR,LF
        .ascii  "$"
m_badasg: .ascii "Invalid Assignment"
        .db     CR,LF
        .ascii  "$"
m_usr0: .ascii  "Active User : $"
m_usr1: .db     CR,LF
        .ascii  "Active Files:$"
m_is:   .ascii  " is $"
m_eq:   .ascii  " =$"
m_dsk0: .ascii  "    $"
m_dsk1: .ascii  " Drive Characteristics"
        .db     CR,LF
        .ascii  "$"
m_dsk2: .ascii  ": 128 Byte Record Capacity"
        .db     CR,LF
        .ascii  "$"
m_dsk3: .ascii  ": Kilobyte Drive  Capacity"
        .db     CR,LF
        .ascii  "$"
m_dsk4: .ascii  ": 32  Byte Directory Entries"
        .db     CR,LF
        .ascii  "$"
m_dsk5: .ascii  ": Checked  Directory Entries"
        .db     CR,LF
        .ascii  "$"
m_dsk6: .ascii  ": Records/ Extent"
        .db     CR,LF
        .ascii  "$"
m_dsk7: .ascii  ": Records/ Block"
        .db     CR,LF
        .ascii  "$"
m_dsk8: .ascii  ": Sectors/ Track"
        .db     CR,LF
        .ascii  "$"
m_dsk9: .ascii  ": Reserved  Tracks"
        .db     CR,LF
        .ascii  "$"
m_val:  .ascii  "Temp R/O Disk: d:=R/O"
        .db     CR,LF
        .ascii  "Set Indicator: d:filename.typ $R/O $R/W $SYS $DIR"
        .db     CR,LF
        .ascii  "Disk Status  : DSK: d:DSK:"
        .db     CR,LF
        .ascii  "User Status  : USR: d:USR:"
        .db     CR,LF
        .ascii  "Iobyte Assign:"
        .db     CR,LF,0

; the I/O byte devices: a logical device, then its 4 physical devices
devtab: .ascii  "CON:TTY:CRT:BAT:UC1:"
        .ascii  "RDR:TTY:PTR:UR1:UR2:"
        .ascii  "PUN:TTY:PTP:UP1:UP2:"
        .ascii  "LST:TTY:CRT:LPT:UL1:"

;-------------------------------------------------------------------------
; Variables

oldsp:  .ds     2
curdsk: .ds     1               ; the drive of the CCP
dsk:    .ds     1               ; the drive at work (0 = A:)
fdrive: .ds     1               ; the drive of the files (1 = A:)
logv:   .ds     2
rov:    .ds     2
isro:   .ds     1
issys:  .ds     1
iob:    .ds     1
cnt:    .ds     1
cnt2:   .ds     1
pdev_n: .ds     1
mask:   .ds     1
tmp:    .ds     2
ent:    .ds     2
best:   .ds     2
ntab:   .ds     2
nleft:  .ds     2
nfree:  .ds     2
fk_byte: .ds    1
fk_bit: .ds     1
sh_n:   .ds     1
attpos: .ds     1
attval: .ds     1
attmsg: .ds     2
users:  .ds     16
sfcb:   .ds     36              ; the search FCB
afcb:   .ds     36              ; the FCB of a file to change

dpb:                            ; copy of the disk parameter block
dpb_spt: .ds    2
dpb_bsh: .ds    1
dpb_blm: .ds    1
dpb_exm: .ds    1
dpb_dsm: .ds    2
dpb_drm: .ds    2
dpb_al0: .ds    1
dpb_al1: .ds    1
dpb_cks: .ds    2
dpb_off: .ds    2

        .ds     96              ; stack
stktop:

table:                          ; the files, ESIZE bytes each
