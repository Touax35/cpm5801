; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; BDOS file functions on B:, through 0005H like a CP/M program. Each
; step prints its letter; a failure prints FAIL after it.

        .title  bdosfile
        .include "io.inc"
        .include "cpm.inc"

NREC    =       130             ; past the first extent (128 records)

        .area   CODE (ABS)
        .org    0x0100

        .macro  bdos fn
        LDI     UL,#fn
        SJP     BDOSV
        .endm

        .macro  ld_y addr
        LDI     YH,#>addr
        LDI     YL,#<addr
        .endm

        ; fail unless Z (FZR), unless not Z (FZS), unless C (FCR)...
        .macro  fzr
        BZS     .+5
        JMP     fail
        .endm
        .macro  fzs
        BZR     .+5
        JMP     fail
        .endm
        .macro  fcs
        BCR     .+5
        JMP     fail
        .endm

        .macro  step c
        LDI     A,#c
        SJP     pstep
        .endm

        ; select B:
        step    'a
        LDI     YL,#1
        bdos    14
        fzr
        ; make TEST.TXT
        step    'b
        ld_y    fcb
        bdos    22
        CPI     A,#0xFF
        fzs
        ; write NREC records: byte 0 is the record number, the rest its
        ; complement
        step    'c
        ld_y    rec
        bdos    26
        LDI     A,#0
        STA     (cnt)
wr1:    SJP     fill
        ld_y    fcb
        bdos    21
        fzr
        LDA     (cnt)
        INC     A
        STA     (cnt)
        CPI     A,#NREC
        BZR     wr1
        ; close
        step    'd
        ld_y    fcb
        bdos    16
        CPI     A,#0xFF
        fzs
        ; open again and read it all back
        step    'e
        SJP     clrfcb
        ld_y    fcb
        bdos    15
        CPI     A,#0xFF
        fzs
        LDI     A,#0
        STA     (cnt)
rd1:    ld_y    fcb
        bdos    20
        fzr
        SJP     check
        LDA     (cnt)
        INC     A
        STA     (cnt)
        CPI     A,#NREC
        BZR     rd1
        ; one more read: end of file
        step    'f
        ld_y    fcb
        bdos    20
        CPI     A,#1
        fzr
        ; 35: file size is NREC
        step    'g
        ld_y    fcb
        bdos    35
        LDA     (fcb+33)
        CPI     A,#NREC
        fzr
        LDA     (fcb+34)
        fzr
        ; 33: random read of record 100
        step    'h
        LDI     A,#100
        STA     (fcb+33)
        LDI     A,#0
        STA     (fcb+34)
        STA     (fcb+35)
        ld_y    fcb
        bdos    33
        fzr
        LDI     A,#100
        STA     (cnt)
        SJP     check
        ; 34: random write of record 200, then the size is 201
        step    'i
        LDI     A,#200
        STA     (cnt)
        SJP     fill
        STA     (fcb+33)
        ld_y    fcb
        bdos    34
        fzr
        ld_y    fcb
        bdos    16
        CPI     A,#0xFF
        fzs
        ld_y    fcb
        bdos    35
        LDA     (fcb+33)
        CPI     A,#201
        fzr
        ; 33: read back record 200 after reopening
        step    'j
        SJP     clrfcb
        ld_y    fcb
        bdos    15
        CPI     A,#0xFF
        fzs
        LDI     A,#200
        STA     (fcb+33)
        LDI     A,#0
        STA     (fcb+34)
        STA     (fcb+35)
        ld_y    fcb
        bdos    33
        fzr
        SJP     check
        ; 17, 18: search for *.TXT, every extent: two, then no more
        step    'k
        ld_y    dirbuf
        bdos    26
        ld_y    wild
        bdos    17
        CPI     A,#4
        fcs            ; A >= 4
        ld_y    wild
        bdos    18
        CPI     A,#4
        fcs
        ld_y    wild
        bdos    18
        CPI     A,#0xFF
        fzr
        ; 23: rename TEST.TXT to KEEP.TXT
        step    'l
        ld_y    ren
        bdos    23
        CPI     A,#0xFF
        fzs
        SJP     clrfcb
        ld_y    fcb
        bdos    15
        CPI     A,#0xFF
        fzr            ; TEST.TXT is gone
        ; make GONE.TXT and delete it with 19
        step    'm
        ld_y    gone
        bdos    22
        CPI     A,#0xFF
        fzs
        ld_y    gone
        bdos    16
        ld_y    gone
        bdos    19
        CPI     A,#0xFF
        fzs
        ld_y    gone
        bdos    15
        CPI     A,#0xFF
        fzr
        ; 24, 27, 31: login vector, allocation vector, DPB
        step    'n
        bdos    24
        LDA     XL
        CPI     A,#2            ; B: logged in (A: by the reset)
        fzr
        bdos    31
        LDA     (X)             ; DPB SPT low byte: 26
        CPI     A,#26
        fzr
        LDI     YH,#>okm
        LDI     YL,#<okm
        bdos    9
        LDI     A,#0
        STA     #(EMU_EXIT)

fail:   ld_y    failm
        bdos    9
        LDI     A,#1
        STA     #(EMU_EXIT)

; PSTEP: print the step letter in A.
pstep:  STA     YL
        bdos    2
        RTN

; FILL: fill rec with the pattern of record (cnt). Returns A = (cnt).
fill:   LDI     XH,#>rec
        LDI     XL,#<rec
        LDA     (cnt)
        SIN     X
        EAI     #0xFF
        LDI     UL,#126
fill1:  SIN     X
        LOP     .+2-fill1
        LDA     (cnt)
        RTN

; CHECK: check the pattern of record (cnt) in rec.
check:  LDI     XH,#>rec
        LDI     XL,#<rec
        LDA     (cnt)
        CPA     (X)
        fzr
        INC     X
        EAI     #0xFF
        STA     (tmp)
        LDI     UL,#126
chk1:   LDA     (tmp)
        CPA     (X)
        fzr
        INC     X
        LOP     .+2-chk1
        RTN

; CLRFCB: reset fcb to TEST.TXT, extent 0, ready to open.
clrfcb: LDI     XH,#>fcb+12
        LDI     XL,#<fcb+12
        LDI     A,#0
        LDI     UL,#23
clr1:   SIN     X
        LOP     .+2-clr1
        RTN

okm:    .ascii  "\r\nBDOS files OK\r\n$"
failm:  .ascii  " FAIL\r\n$"
fcb:    .db     0
        .ascii  "TEST    TXT"
        .ds     24
wild:   .db     0
        .ascii  "????????TXT?"  ; ex = '?': every extent
        .ds     23
gone:   .db     0
        .ascii  "GONE    TXT"
        .ds     24
ren:    .db     0
        .ascii  "TEST    TXT"
        .db     0,0,0,0
        .db     0
        .ascii  "KEEP    TXT"
        .ds     8
cnt:    .ds     1
tmp:    .ds     1
rec:    .ds     128
dirbuf: .ds     128
