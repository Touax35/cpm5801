; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; DDT: the debugger, for CP/M-5801. A new LH5801 program with the main
; commands of the CP/M 2.2 DDT, and an LH5801 disassembler. "DDT" or
; "DDT NAME.COM" (or NAME.HEX). The prompt is '-'. Numbers are hex.
;
;   D[s][,e]        dump memory (192 bytes, or s to e)
;   L[s][,e]        list (disassemble) 12 instructions, or s to e
;   S s             set memory from s: each line a byte, '.' ends
;   F s,e,b         fill s..e with b
;   M s,e,d         move s..e to d
;   H a,b           hex sum and difference
;   G[s][,b[,c]]    go to s (or the PC), stopping at b or c: "*addr"
;   X               the registers of the program
;   I name          set the file name (FCB at 005CH) and the tail
;   R               read the file: .HEX in Intel HEX, else at 0100H
;   G0              leave (warm boot); so does ^C at the prompt
;
; DDT runs at BODY, and changes the BDOS jump at 0005H to go through
; BODY: the programs it runs have 0100H to BODY-1. A breakpoint is a
; VEJ F6 (one byte), whose vector DDT takes; the Z flag is lost there.
;
; DDT.COM holds a loader at 0100H, then the code for BODY, which the
; loader copies there (tools/hex2com.py puts it after the loader).

        .title  ddt
        .include "cpm.inc"
        .include "util.inc"

BODY    =       0xC000
BRKOP   =       0xF6            ; VEJ F6
BRKVEC  =       0xFFF6

        .macro  pmsg m
        ld_y    m
        SJP     pstr
        .endm
        .macro  ldxm v                  ; X = (v), low byte first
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
        .macro  ldym v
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

;-------------------------------------------------------------------------
; The loader, at 0100H

        .area   CODE (ABS)
        .org    0x0100

        ld_x    bodyimg
        ld_y    BODY
        LDI     UH,#>(bodyend-BODY)
        LDI     UL,#<(bodyend-BODY)
ld1:    LIN     X
        SIN     Y
        DEC     U
        LDA     UL
        BZR     ld1
        LDA     UH
        BZR     ld1
        JMP     init
bodyimg:                        ; the image of BODY: nothing after it

;-------------------------------------------------------------------------
; DDT, at BODY

        .org    BODY

        JMP     BDOSE           ; 0005H comes here

init:   LDI     S,#stktop-1
        LDI     A,#0xBA         ; 0005H: JMP BODY
        STA     (BDOSV)
        LDI     A,#>BODY
        STA     (BDOSV+1)
        LDI     A,#<BODY
        STA     (BDOSV+2)
        LDI     A,#>brk         ; the breakpoint vector
        STA     (BRKVEC)
        LDI     A,#<brk
        STA     (BRKVEC+1)
        pmsg    m_sign
        ; the program: PC 0100H, a stack below DDT that returns to 0000H
        LDI     A,#0
        STA     (BODY-1)
        STA     (BODY-2)
        STA     (sv_a)
        STA     (sv_t)
        STA     (sv_x)
        STA     (sv_x+1)
        STA     (sv_y)
        STA     (sv_y+1)
        STA     (sv_u)
        STA     (sv_u+1)
        STA     (nbrk)
        ld_x    BODY-3
        stxm    sv_s
        ld_x    0x0100
        stxm    sv_p
        stxm    daddr
        stxm    laddr
        LDA     (FCB+1)         ; "DDT NAME": read it
        CPI     A,#0x20
        BZS     cmdloop
        SJP     c_r1

cmdloop:
        LDI     S,#stktop-1
        SJP     crlf
        LDI     A,#'-
        SJP     putc
        LDI     A,#126
        STA     (lbuf)
        ld_y    lbuf
        bdos    C_READSTR
        SJP     crlf
        ld_x    lbuf+1          ; upper case, zero ended
        LDA     (X)
        STA     UL
        INC     X
cl1:    LDA     UL
        BZS     cl3
        LDA     (X)
        CPI     A,#'a
        BCR     cl2
        CPI     A,#'z+1
        BCS     cl2
        ANI     A,#0x5F
        STA     (X)
cl2:    INC     X
        DEC     UL
        BCH     cl1
cl3:    LDI     A,#0
        STA     (X)
        ld_x    lbuf+2
        SJP     skipbl
        LDA     (X)
        BZS     cmdloop
        INC     X
        STA     (cmdch)
        CPI     A,#'I           ; I takes a name, not numbers
        jz      c_i
        SJP     getargs
        LDA     (cmdch)
        CPI     A,#'D
        jz      c_d
        CPI     A,#'L
        jz      c_l
        CPI     A,#'S
        jz      c_s
        CPI     A,#'F
        jz      c_f
        CPI     A,#'M
        jz      c_m
        CPI     A,#'H
        jz      c_h
        CPI     A,#'G
        jz      c_g
        CPI     A,#'X
        jz      c_x
        CPI     A,#'R
        jz      c_r
error:  LDI     A,#'?
        SJP     putc
        JMP     cmdloop

;-------------------------------------------------------------------------
; Arguments: up to 3 hex numbers, separated by commas or blanks.
; nargs, arg1..arg3; had1 = 1 if the first one is there (G,b).

getargs:
        LDI     A,#0
        STA     (nargs)
        STA     (had1)
        SJP     skipbl
        LDA     (X)
        BZS     ga9
        CPI     A,#',
        BZS     ga2             ; no first number
        SJP     gethex
        jcr     error
        stym    arg1
        LDI     A,#1
        STA     (had1)
        STA     (nargs)
ga1:    SJP     skipbl
        LDA     (X)
        BZS     ga9
        CPI     A,#',
        jnz     error
ga2:    INC     X
        LDA     (nargs)         ; a missing first number counts
        BZR     ga3
        LDI     A,#1
        STA     (nargs)
ga3:    SJP     gethex
        jcr     error
        LDA     (nargs)
        CPI     A,#3
        jz      error
        CPI     A,#2
        BZS     ga4
        stym    arg2
        BCH     ga5
ga4:    stym    arg3
ga5:    LDA     (nargs)
        INC     A
        STA     (nargs)
        BCH     ga1
ga9:    RTN

; GETHEX: Y = the hex number at X; C set if there was one.
gethex: SJP     skipbl
        LDI     YH,#0
        LDI     YL,#0
        LDI     A,#0
        STA     (cnt)
gh1:    LDA     (X)
        SJP     hexval
        BCR     gh2
        PSH     A               ; Y = Y*16 + A
        LDI     UL,#3
gh1a:   LDA     YL
        SHL
        STA     YL
        LDA     YH
        ROL
        STA     YH
        LOP     .+2-gh1a
        POP     A
        ORA     (zero)          ; (A in the low nibble of YL)
        STA     (tmp)
        LDA     YL
        ORA     (tmp)
        STA     YL
        INC     X
        LDI     A,#1
        STA     (cnt)
        BCH     gh1
gh2:    LDA     (cnt)
        BZS     gh3
        SEC
        RTN
gh3:    REC
        RTN

; HEXVAL: A = the value of the hex digit A; C set if it is one.
hexval: CPI     A,#'0
        BCR     hv9
        CPI     A,#'9+1
        BCS     hv1
        SEC
        SBI     A,#'0
        SEC
        RTN
hv1:    CPI     A,#'A
        BCR     hv9
        CPI     A,#'F+1
        BCS     hv8
        SEC
        SBI     A,#'A-10
        SEC
        RTN
hv8:    REC
hv9:    RTN

; SKIPBL: skip the blanks at X.
skipbl: LDA     (X)
        CPI     A,#0x20
        BZR     sb1
        INC     X
        BCH     skipbl
sb1:    RTN

;-------------------------------------------------------------------------
; D, L, S, F, M, H

c_d:    LDA     (nargs)
        BZS     cd1
        LDA     (had1)
        BZS     cd1
        ldxm    arg1
        stxm    daddr
cd1:    ldxm    daddr           ; the end: arg2, or 12 lines
        stxm    arg1
        LDA     (nargs)
        CPI     A,#2
        BCS     cd2
        LDA     XL
        REC
        ADI     A,#191
        STA     (arg2)
        LDA     XH
        ADI     A,#0
        STA     (arg2+1)
        BCR     cd2
        LDI     A,#0xFF         ; not past FFFFH
        STA     (arg2)
        STA     (arg2+1)
cd2:    ; a line: address, up to 16 bytes, their characters
        ldxm    arg1
        stxm    lstart
        SJP     phex4
        LDI     UL,#16
cd3:    SJP     blank
        LDA     (X)
        SJP     phex
        SJP     atend           ; X = arg2? (then stop the line)
        BZS     cd4
        INC     X
        DEC     UL
        BZR     cd3
        BCH     cd5
cd4:    INC     X
cd5:    stxm    arg1
        SJP     blank
        ldxm    lstart          ; the characters
cd6:    LDA     (X)
        CPI     A,#0x20
        BCR     cd7
        CPI     A,#0x7F
        BCR     cd8
cd7:    LDI     A,#'.
cd8:    SJP     putc
        INC     X
        LDA     XL
        CPA     (arg1)
        BZR     cd6
        LDA     XH
        CPA     (arg1+1)
        BZR     cd6
        SJP     crlf
        ldxm    arg1
        stxm    daddr
        ; the end?
        LDA     XL              ; X = 0: past FFFFH
        BZR     cd9
        LDA     XH
        BZS     cdx
cd9:    SJP     brkkey
        BCS     cdx
        ldxm    arg1            ; X - 1 < arg2: on
        DEC     X
        SJP     atend
        BZR     cd2
cdx:    JMP     cmdloop

; ATEND: Z set if X = arg2.
atend:  LDA     XL
        CPA     (arg2)
        BZR     ae1
        LDA     XH
        CPA     (arg2+1)
ae1:    RTN

c_l:    LDA     (had1)
        BZS     cl_1
        ldxm    arg1
        stxm    laddr
cl_1:   LDI     A,#12
        STA     (cnt)
cl_2:   ldxm    laddr
        SJP     phex4
        SJP     blank
        SJP     blank
        SJP     disone
        stxm    laddr
        SJP     crlf
        SJP     brkkey
        BCS     cl_9
        LDA     (nargs)         ; L s,e: until past e
        CPI     A,#2
        BCR     cl_3
        ldxm    laddr
        DEC     X
        LDA     XH
        CPA     (arg2+1)
        BCR     cl_2
        BZR     cl_9
        LDA     XL
        CPA     (arg2)
        BCR     cl_2
        BCH     cl_9
cl_3:   LDA     (cnt)
        DEC     A
        STA     (cnt)
        BZR     cl_2
cl_9:   JMP     cmdloop

c_s:    LDA     (had1)
        jz      error
        ldxm    arg1
cs1:    stxm    arg1
        SJP     phex4
        SJP     blank
        LDA     (X)
        SJP     phex
        SJP     blank
        LDI     A,#126
        STA     (lbuf)
        ld_y    lbuf
        bdos    C_READSTR
        SJP     crlf
        ld_x    lbuf+2          ; zero ended
        LDA     (lbuf+1)
        ADR     X
        LDI     A,#0
        STA     (X)
        ld_x    lbuf+2
        SJP     skipbl
        LDA     (X)
        BZS     cs2             ; empty: the next one
        CPI     A,#'.
        jz      cmdloop
        SJP     gethex
        jcr     error
        ldxm    arg1
        LDA     YL
        STA     (X)
cs2:    ldxm    arg1
        INC     X
        BCH     cs1

c_f:    LDA     (nargs)
        CPI     A,#3
        jnz     error
        ldxm    arg1
cf1:    LDA     (arg3)
        STA     (X)
        SJP     atend
        jz      cmdloop
        INC     X
        BCH     cf1

c_m:    LDA     (nargs)
        CPI     A,#3
        jnz     error
        ; up (d > s): from the end down; else from the start up
        ldym    arg1
        ldxm    arg3
        LDA     XH
        CPA     YH
        BZR     cm1
        LDA     XL
        CPA     YL
cm1:    BCR     cm3             ; d < s
        BZS     cm9             ; d = s
        ; X = d + (e - s), Y = e: down
        ldxm    arg2
        LDA     XL
        SEC
        SBC     (arg1)
        STA     XL
        LDA     XH
        SBC     (arg1+1)
        STA     XH
        LDA     XL
        REC
        ADC     (arg3)
        STA     XL
        LDA     XH
        ADC     (arg3+1)
        STA     XH
        ldym    arg2
cm2:    LDA     (Y)
        STA     (X)
        LDA     YL
        CPA     (arg1)
        BZR     cm2a
        LDA     YH
        CPA     (arg1+1)
        BZS     cm9
cm2a:   DEC     X
        DEC     Y
        BCH     cm2
cm3:    ldxm    arg1            ; up: X = s, Y = d
        ldym    arg3
cm4:    LDA     (X)
        STA     (Y)
        SJP     atend
        BZS     cm9
        INC     X
        INC     Y
        BCH     cm4
cm9:    JMP     cmdloop

c_h:    LDA     (nargs)
        CPI     A,#2
        jnz     error
        ldxm    arg1            ; a+b
        LDA     XL
        REC
        ADC     (arg2)
        STA     XL
        LDA     XH
        ADC     (arg2+1)
        STA     XH
        SJP     phex4
        SJP     blank
        ldxm    arg1            ; a-b
        LDA     XL
        SEC
        SBC     (arg2)
        STA     XL
        LDA     XH
        SBC     (arg2+1)
        STA     XH
        SJP     phex4
        JMP     cmdloop

;-------------------------------------------------------------------------
; G, X, the breakpoints

c_g:    LDA     (had1)
        BZS     cg1
        ldxm    arg1
        stxm    sv_p
cg1:    ; breakpoints: arg2, arg3
        LDI     A,#0
        STA     (nbrk)
        LDA     (nargs)
        CPI     A,#2
        BCR     go
        ldxm    arg2
        stxm    bp1
        LDA     (X)
        STA     (bp1v)
        LDI     A,#BRKOP
        STA     (X)
        LDI     A,#1
        STA     (nbrk)
        LDA     (nargs)
        CPI     A,#3
        BCR     go
        ldxm    arg3
        stxm    bp2
        LDA     (X)
        STA     (bp2v)
        LDI     A,#BRKOP
        STA     (X)
        LDI     A,#2
        STA     (nbrk)

go:     ; T, PCL, PCH under the stack of the program, then RTI
        ldxm    sv_s
        LDA     (sv_t)
        STA     (X)
        DEC     X
        LDA     (sv_p)
        STA     (X)
        DEC     X
        LDA     (sv_p+1)
        STA     (X)
        DEC     X
        STX     S
        LDA     (sv_u)
        STA     UL
        LDA     (sv_u+1)
        STA     UH
        LDA     (sv_y)
        STA     YL
        LDA     (sv_y+1)
        STA     YH
        LDA     (sv_x)
        STA     XL
        LDA     (sv_x+1)
        STA     XH
        LDA     (sv_a)
        RTI

; BRK: a VEJ F6 comes here, with the address after it on the stack.
brk:    STA     (sv_a)
        TTA
        STA     (sv_t)
        LDA     XL
        STA     (sv_x)
        LDA     XH
        STA     (sv_x+1)
        LDA     YL
        STA     (sv_y)
        LDA     YH
        STA     (sv_y+1)
        LDA     UL
        STA     (sv_u)
        LDA     UH
        STA     (sv_u+1)
        POP     X               ; the breakpoint: the return address - 1
        DEC     X
        stxm    sv_p
        LDX     S
        stxm    sv_s
        LDI     S,#stktop-1
        SJP     clrbrk
        LDI     A,#'*
        SJP     putc
        ldxm    sv_p
        SJP     phex4
        JMP     cmdloop

; CLRBRK: put back the bytes under the breakpoints.
clrbrk: LDA     (nbrk)
        BZS     cb9
        ldxm    bp1
        LDA     (bp1v)
        STA     (X)
        LDA     (nbrk)
        CPI     A,#2
        BCR     cb9
        ldxm    bp2
        LDA     (bp2v)
        STA     (X)
cb9:    LDI     A,#0
        STA     (nbrk)
        RTN

c_x:    ; A=00 X=0000 Y=0000 U=0000 S=0000 P=0100 HVZIC
        pmsg    m_xa
        LDA     (sv_a)
        SJP     phex
        pmsg    m_xx
        ldxm    sv_x
        SJP     phex4
        pmsg    m_xy
        ldxm    sv_y
        SJP     phex4
        pmsg    m_xu
        ldxm    sv_u
        SJP     phex4
        pmsg    m_xs
        ldxm    sv_s
        SJP     phex4
        pmsg    m_xp
        ldxm    sv_p
        SJP     phex4
        SJP     blank
        ld_x    m_flags         ; H V Z I C: bits 4..0
        LDA     (sv_t)
        SHL
        SHL
        SHL
        STA     (tmp)
        LDI     UL,#4
cx1:    LDA     (tmp)
        SHL
        STA     (tmp)
        LDA     (X)
        BCS     cx2
        LDI     A,#'-
cx2:    SJP     putc
        INC     X
        LOP     .+2-cx1
        SJP     crlf
        ldxm    sv_p            ; and the instruction there
        SJP     phex4
        SJP     blank
        SJP     blank
        SJP     disone
        JMP     cmdloop

;-------------------------------------------------------------------------
; I, R

c_i:    ; the tail: the rest of the line, with its blank, at 0080H
        PSH     X
        ld_y    BUFF+1
        LDI     A,#0
        STA     (cnt)
ci1:    LDA     (X)
        STA     (Y)
        BZS     ci2
        INC     X
        INC     Y
        LDA     (cnt)
        INC     A
        STA     (cnt)
        BCH     ci1
ci2:    LDA     (cnt)
        STA     (BUFF)
        POP     X
        ; the FCB at 005CH: d:NAME.TYP
        SJP     skipbl
        ld_y    FCB
        LDI     A,#0
        STA     (Y)
        INC     X
        LDA     (X)
        DEC     X
        CPI     A,#':
        BZR     ci3
        LDA     (X)
        SEC
        SBI     A,#'A-1
        STA     (Y)
        INC     X
        INC     X
ci3:    INC     Y
        LDI     UH,#8
        SJP     field
        LDA     (X)
        CPI     A,#'.
        BZR     ci4
        INC     X
ci4:    LDI     UH,#3
        SJP     field
        LDI     A,#0            ; EX .. CR
        LDI     UL,#23
ci5:    STA     (Y)
        INC     Y
        LOP     .+2-ci5
        JMP     cmdloop

; FIELD: UH characters of a name from X to Y, blank filled.
field:  LDA     (X)
        BZS     fd2
        CPI     A,#'.
        BZS     fd2
        CPI     A,#0x20
        BZS     fd2
        STA     (Y)
        INC     X
        INC     Y
        DEC     UH
        BZR     field
fd1:    LDA     (X)             ; drop the rest
        BZS     fd3
        CPI     A,#'.
        BZS     fd3
        CPI     A,#0x20
        BZS     fd3
        INC     X
        BCH     fd1
fd2:    LDI     A,#0x20
        STA     (Y)
        INC     Y
        DEC     UH
        BZR     fd2
fd3:    RTN

c_r:    SJP     c_r1
        JMP     cmdloop

; C_R1: read the file of the FCB.
c_r1:   LDI     A,#0
        STA     (FCB+12)
        STA     (FCB+32)
        ld_y    FCB
        bdos    F_OPEN
        CPI     A,#0xFF
        BZR     cr1
        LDI     A,#'?
        JMP     putc
cr1:    ld_x    0x0100
        stxm    nextad
        LDA     (FCB+9)         ; .HEX?
        CPI     A,#'H
        BZR     cr2
        LDA     (FCB+10)
        CPI     A,#'E
        BZR     cr2
        LDA     (FCB+11)
        CPI     A,#'X
        jz      rdhex
cr2:    ; binary: records at 0100H, below DDT
        ldxm    nextad
        LDA     XH
        CPI     A,#>BODY
        BCS     crfull
        LDA     XL
        STA     YL
        LDA     XH
        STA     YH
        bdos    F_DMAOFF
        ld_y    FCB
        bdos    F_READ
        CPI     A,#0
        BZR     cr3
        ldxm    nextad
        LDI     A,#128
        ADR     X
        stxm    nextad
        BCH     cr2
crfull: LDI     A,#'?
        SJP     putc
cr3:    ld_y    BUFF
        bdos    F_DMAOFF
        ld_x    0x0100
        stxm    sv_p
        ; NEXT  PC
        pmsg    m_next
        ldxm    nextad
        SJP     phex4
        SJP     blank
        ldxm    sv_p
        JMP     phex4

; RDHEX: Intel HEX records ":llaaaatt..cc"; nextad = the highest + 1.
rdhex:  LDI     A,#0
        STA     (nextad)
        STA     (nextad+1)
        LDI     A,#128
        STA     (rptr)
rh1:    SJP     rdch            ; to the ':'
        BCR     cr3
        CPI     A,#':
        BZR     rh1
        SJP     rdbyte
        STA     (cnt)           ; ll
        SJP     rdbyte
        STA     (hexad+1)       ; aaaa
        SJP     rdbyte
        STA     (hexad)
        SJP     rdbyte          ; tt
        CPI     A,#1
        BZS     cr3             ; the end record
        CPI     A,#0
        BZR     rh1
rh2:    LDA     (cnt)
        BZS     rh1
        DEC     A
        STA     (cnt)
        SJP     rdbyte
        PSH     A
        ldxm    hexad
        POP     A
        STA     (X)
        INC     X
        stxm    hexad
        LDA     XH              ; nextad = max(nextad, X)
        CPA     (nextad+1)
        BCR     rh2
        BZR     rh3
        LDA     XL
        CPA     (nextad)
        BCR     rh2
rh3:    stxm    nextad
        BCH     rh2

; RDBYTE: two hex digits of the file.
rdbyte: SJP     rdch
        SJP     hexval
        SHL
        SHL
        SHL
        SHL
        STA     (tmp)
        SJP     rdch
        SJP     hexval
        ORA     (tmp)
        RTN

; RDCH: A = the next character of the file; C clear at its end.
rdch:   LDA     (rptr)
        CPI     A,#128
        BZR     rc1
        ld_y    rbuf
        bdos    F_DMAOFF
        ld_y    FCB
        bdos    F_READ
        CPI     A,#0
        BZR     rc9
        LDI     A,#0
        STA     (rptr)
rc1:    ld_x    rbuf
        ADR     X
        LDA     (rptr)
        INC     A
        STA     (rptr)
        LDA     (X)
        CPI     A,#0x1A
        BZS     rc9
        SEC
        RTN
rc9:    REC
        RTN

;-------------------------------------------------------------------------
; The disassembler

; DISONE: print the instruction at X; X = the next one.
disone: LDA     (X)
        INC     X
        STA     (opc)
        ld_y    dis_t0
        CPI     A,#0xFD
        BZR     do1
        LDA     (X)             ; FD: the second byte
        INC     X
        STA     (opc)
        ld_y    dis_fd
do1:    LDA     (opc)           ; Y = the entry: table + 2*opcode
        ADR     Y
        LDA     (opc)
        ADR     Y
        LDA     (Y)             ; the mnemonic
        STA     (tmp)
        INC     Y
        LDA     (Y)             ; the format
        STA     (fmt)
        PSH     X
        ld_x    dis_mn          ; X = dis_mn + 3*mnemonic
        LDA     (tmp)
        ADR     X
        ADR     X
        ADR     X
        LDI     UL,#2
do2:    LDA     (X)
        INC     X
        SJP     putc
        LOP     .+2-do2
        ld_x    dis_fa          ; the format string
        LDA     (fmt)
        ADR     X
        ADR     X
        LDA     (X)
        STA     YH
        INC     X
        LDA     (X)
        STA     YL
        POP     X
        LDA     (Y)
        BZS     do9
        SJP     blank
do3:    LDA     (Y)
        BZS     do9
        INC     Y
        CPI     A,#'@
        BZR     do4
        LDA     (X)             ; a 16-bit address, high byte first
        INC     X
        SJP     phex
        LDA     (X)
        INC     X
        SJP     phex
        BCH     do3
do4:    CPI     A,#'$
        BZR     do5
        LDA     (X)
        INC     X
        SJP     phex
        BCH     do3
do5:    CPI     A,#'>
        BZR     do6
        LDA     (X)             ; target = next + i
        INC     X
        PSH     X
        ADR     X
        SJP     phex4
        POP     X
        BCH     do3
do6:    CPI     A,#'<
        BZR     do7
        LDA     (X)             ; target = next - i
        INC     X
        STA     (tmp)
        PSH     X
        LDA     XL
        SEC
        SBC     (tmp)
        STA     XL
        LDA     XH
        SBI     A,#0
        STA     XH
        SJP     phex4
        POP     X
        BCH     do3
do7:    CPI     A,#'%
        BZR     do8
        LDA     (opc)
        SJP     phex
        BCH     do3
do8:    SJP     putc
        BCH     do3
do9:    RTN

; PHEX4: print X in hex.
phex4:  LDA     XH
        SJP     phex
        LDA     XL
        JMP     phex

; BRKKEY: C set if a key was pressed (it is read).
brkkey: PSH     X
        bdos    C_STAT
        POP     X
        CPI     A,#0
        BZS     bk1
        PSH     X
        bdos    C_READ
        POP     X
        SEC
        RTN
bk1:    REC
        RTN

        .include "lib.inc"
        .include "distab.inc"

m_sign: .ascii  "DDT-5801 VERS 1.0"
        .db     CR,LF
        .ascii  "$"
m_next: .ascii  "NEXT  PC"
        .db     CR,LF
        .ascii  "$"
m_xa:   .ascii  "A=$"
m_xx:   .ascii  " X=$"
m_xy:   .ascii  " Y=$"
m_xu:   .ascii  " U=$"
m_xs:   .ascii  " S=$"
m_xp:   .ascii  " P=$"
m_flags: .ascii "HVZIC"
zero:   .db     0

cmdch:  .db     0
nargs:  .db     0
had1:   .db     0
cnt:    .db     0
tmp:    .db     0
opc:    .db     0
fmt:    .db     0
nbrk:   .db     0
bp1v:   .db     0
bp2v:   .db     0
rptr:   .db     0
arg1:   .dw     0
arg2:   .dw     0
arg3:   .dw     0
daddr:  .dw     0
laddr:  .dw     0
lstart: .dw     0
nextad: .dw     0
hexad:  .dw     0
bp1:    .dw     0
bp2:    .dw     0
sv_a:   .db     0               ; the registers of the program
sv_t:   .db     0
sv_x:   .dw     0               ; (these are low byte first)
sv_y:   .dw     0
sv_u:   .dw     0
sv_s:   .dw     0
sv_p:   .dw     0
lbuf:   .ds     130
rbuf:   .ds     128
        .ds     64
stktop:
bodyend:
