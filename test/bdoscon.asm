; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; BDOS console functions, called through 0005H like a CP/M program.

        .title  bdoscon
        .include "io.inc"
        .include "cpm.inc"

        .area   CODE (ABS)
        .org    0x0100

        .macro  bdos fn
        LDI     UL,#fn
        SJP     BDOSV
        .endm

        ; 2: console output
        LDI     YL,#'H
        bdos    2
        LDI     YL,#'i
        bdos    2
        ; 9: print string
        LDI     YH,#>msg1
        LDI     YL,#<msg1
        bdos    9
        ; 12: version, 22H in A and in X
        bdos    12
        CPI     A,#0x22
        BZR     fail
        LDA     XL
        CPI     A,#0x22
        BZR     fail
        LDA     XH
        BZR     fail
        ; 1: console input with echo: 'a'
        bdos    1
        CPI     A,#'a
        BZR     fail
        LDI     YH,#>crlf
        LDI     YL,#<crlf
        bdos    9
        ; 10: read console buffer: "hello"
        LDI     A,#20
        STA     (buf)
        LDI     YH,#>buf
        LDI     YL,#<buf
        bdos    10
        LDA     (buf+1)
        CPI     A,#5
        BZR     fail
        LDI     A,#'$
        STA     (buf+7)
        LDI     YH,#>gotm
        LDI     YL,#<gotm
        bdos    9
        LDI     YH,#>(buf+2)
        LDI     YL,#<(buf+2)
        bdos    9
        LDI     YH,#>crlf
        LDI     YL,#<crlf
        bdos    9
        ; 11: console status: 'z' is waiting. CP/M 2.2 returns 01H and
        ; keeps the character for the next console input.
        ; Wait for it, as the emulator shows a piped key only to a
        ; program that waits.
const1: bdos    11
        CPI     A,#0
        BZS     const1
        CPI     A,#1
        BZR     fail
        bdos    1
        CPI     A,#'z
        BZR     fail
        ; 6: direct console output
        LDI     YL,#'!
        bdos    6
        ; 25: current disk is A:
        bdos    25
        BZR     fail
        ; 14: select B:, then 25 again
        LDI     YL,#1
        bdos    14
        bdos    25
        CPI     A,#1
        BZR     fail
        ; 7, 8: IOBYTE
        LDI     YL,#0x95
        bdos    8
        bdos    7
        CPI     A,#0x95
        BZR     fail
        ; 5: list output
        LDI     YL,#'P
        bdos    5
        LDI     YH,#>okm
        LDI     YL,#<okm
        bdos    9
        LDI     A,#0
        STA     #(EMU_EXIT)

fail:   LDI     YH,#>failm
        LDI     YL,#<failm
        bdos    9
        LDI     A,#1
        STA     #(EMU_EXIT)

msg1:   .ascii  " from the BDOS\r\n$"
crlf:   .ascii  "\r\n$"
gotm:   .ascii  "got $"
okm:    .ascii  "\r\nBDOS console OK\r\n$"
failm:  .ascii  "\r\nFAIL\r\n$"
buf:    .ds     24
